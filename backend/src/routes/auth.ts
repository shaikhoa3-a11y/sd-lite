import {Router} from "express";
import {z} from "zod";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import {pool} from "../db/pool.js";
import {config} from "../config.js";
import {authenticate} from "../middleware/auth.js";
import {verifyFirebaseIdToken} from "../firebase/admin.js";
import {ensureBackendUser} from "../firebase/identity.js";

export const authRouter=Router();

/** Establishes the matching backend profile for the currently authenticated Firebase user. */
authRouter.post("/session",async(req,res,next)=>{
  const authorization=req.header("authorization") || "";
  if(!authorization.startsWith("Bearer ")){res.status(401).json({error:"missing_firebase_token"});return;}
  try {
    const decoded=await verifyFirebaseIdToken(authorization.slice(7));
    const account=await ensureBackendUser(decoded);
    if(account.status!=="active"){res.status(403).json({error:"account_not_active"});return;}
    res.setHeader("Cache-Control","no-store");
    res.json({user:{id:account.id,email:account.email,role:account.role,status:account.status}});
  } catch(error) {
    next(error);
  }
});

authRouter.post("/register",async(req,res,next)=>{
  try {
    const input=z.object({
      email:z.string().email().max(254),
      displayName:z.string().min(2).max(80),
      password:z.string().min(10).max(72)
    }).parse(req.body);
    const hash=await bcrypt.hash(input.password,12);
    const q=await pool.query(
      "INSERT INTO users(email,display_name,password_hash,status) VALUES($1,$2,$3,'pending') RETURNING id,email,display_name,status",
      [input.email.toLowerCase(),input.displayName,hash]
    );
    const verificationToken=jwt.sign(
      {userId:q.rows[0].id,role:"user",scope:"email_verification"},
      config.jwtSecret,
      {expiresIn:"15m",issuer:"sd-lite-api",audience:"sd-lite-app"}
    );
    res.status(201).json({
      user:q.rows[0],
      verificationToken,
      verificationTokenExpiresIn:900,
      next:"email_verification_required",
      message:"تم إنشاء الحساب. استخدم رمز التحقق المرسل إلى بريدك الإلكتروني."
    });
  } catch(e:any) {
    if(e?.code==="23505"){res.status(409).json({error:"email_already_registered"});return;}
    next(e);
  }
});

authRouter.post("/login",async(req,res,next)=>{
  try {
    const input=z.object({email:z.string().email(),password:z.string().min(1)}).parse(req.body);
    const q=await pool.query(
      "SELECT id,email,password_hash,role,status,email_verified_at FROM users WHERE email=$1",
      [input.email.toLowerCase()]
    );
    const u=q.rows[0];
    if(!u||!(await bcrypt.compare(input.password,u.password_hash))){
      res.status(401).json({error:"invalid_credentials"});return;
    }
    if(u.status!=="active"||!u.email_verified_at){
      res.status(403).json({error:"account_not_active_or_email_unverified"});return;
    }
    const token=jwt.sign(
      {userId:u.id,role:u.role},
      config.jwtSecret,
      {expiresIn:"20m",issuer:"sd-lite-api",audience:"sd-lite-app"}
    );
    res.json({accessToken:token,tokenType:"Bearer",expiresIn:1200,user:{id:u.id,email:u.email,role:u.role}});
  } catch(e) { next(e); }
});

authRouter.get("/me",authenticate,async(req,res,next)=>{
  try {
    const q=await pool.query(
      "SELECT id,email,display_name,role,status,email_verified_at,created_at FROM users WHERE id=$1",
      [req.auth!.userId]
    );
    if(!q.rowCount){res.status(404).json({error:"not_found"});return;}
    res.json(q.rows[0]);
  } catch(e) { next(e); }
});
