import type {Request,Response,NextFunction} from "express";
import jwt from "jsonwebtoken";
import {config} from "../config.js";
import {pool} from "../db/pool.js";

export type Role="user"|"support"|"moderator"|"admin"|"owner";
type AuthClaims={userId:string;role:Role;scope?:"email_verification"};
declare global {namespace Express {interface Request {auth?:AuthClaims}}}

function bearerToken(req:Request) {
  const header=req.header("authorization");
  return header?.startsWith("Bearer ") ? header.slice(7) : null;
}

export async function authenticate(req:Request,res:Response,next:NextFunction) {
  const token=bearerToken(req);
  if(!token){res.status(401).json({error:"unauthorized"});return;}
  let claims:AuthClaims;
  try {
    claims=jwt.verify(token,config.jwtSecret,{issuer:"sd-lite-api",audience:"sd-lite-app"}) as AuthClaims;
  } catch {
    res.status(401).json({error:"invalid_token"});
    return;
  }
  if(claims.scope==="email_verification"){res.status(403).json({error:"verification_token_scope"});return;}
  if(typeof claims.userId!=="string" || !claims.userId){
    res.status(401).json({error:"invalid_token"});
    return;
  }
  try {
    // JWTs are short-lived, but role changes and suspensions must take effect
    // immediately rather than waiting for an already-issued token to expire.
    const result=await pool.query(
      "SELECT role,status,email_verified_at FROM users WHERE id=$1",
      [claims.userId]
    );
    const account=result.rows[0];
    if(!account || account.status!=="active" || !account.email_verified_at){
      res.status(403).json({error:"account_not_active"});
      return;
    }
    if(!(account.role in rank)){
      res.status(403).json({error:"invalid_account_role"});
      return;
    }
    req.auth={userId:claims.userId,role:account.role as Role};
    next();
  } catch(error) {
    next(error);
  }
}

export function authenticateEmailVerification(req:Request,res:Response,next:NextFunction) {
  const token=bearerToken(req);
  if(!token){res.status(401).json({error:"unauthorized"});return;}
  try {
    const claims=jwt.verify(token,config.jwtSecret,{issuer:"sd-lite-api",audience:"sd-lite-app"}) as AuthClaims;
    if(claims.scope!=="email_verification" || !claims.userId){res.status(403).json({error:"verification_token_required"});return;}
    req.auth={userId:claims.userId,role:"user",scope:"email_verification"};
    next();
  } catch {
    res.status(401).json({error:"invalid_token"});
  }
}

const rank:Record<Role,number>={user:0,support:1,moderator:2,admin:3,owner:4};
export function requireRole(min:Role) {
  return (req:Request,res:Response,next:NextFunction)=>{
    if(!req.auth || req.auth.scope || rank[req.auth.role]<rank[min]){
      res.status(403).json({error:"forbidden"});
      return;
    }
    next();
  };
}
