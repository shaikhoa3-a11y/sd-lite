import type {Request,Response,NextFunction} from "express";
import jwt from "jsonwebtoken";
import {config} from "../config.js";
import {verifyFirebaseIdToken} from "../firebase/admin.js";
import {ensureBackendUser} from "../firebase/identity.js";

export type Role="user"|"support"|"moderator"|"admin"|"owner";
type AuthClaims={userId:string;role:Role;scope?:"email_verification"};
declare global {namespace Express {interface Request {auth?:AuthClaims}}}

function bearerToken(req:Request) {
  const header=req.header("authorization");
  return header?.startsWith("Bearer ") ? header.slice(7) : null;
}

const rank:Record<Role,number>={user:0,support:1,moderator:2,admin:3,owner:4};

/** Mobile API requests use Firebase ID tokens; user identity and role are resolved server-side. */
export async function authenticate(req:Request,res:Response,next:NextFunction) {
  const token=bearerToken(req);
  if(!token){res.status(401).json({error:"unauthorized"});return;}
  let decoded;
  try {
    decoded=await verifyFirebaseIdToken(token);
  } catch {
    res.status(401).json({error:"invalid_firebase_token"});
    return;
  }
  try {
    const account=await ensureBackendUser(decoded);
    if(!account || account.status!=="active"){
      res.status(403).json({error:"account_not_active"});
      return;
    }
    if(!(account.role in rank)){
      res.status(403).json({error:"invalid_account_role"});
      return;
    }
    req.auth={userId:account.id,role:account.role as Role};
    next();
  } catch(error) {
    next(error);
  }
}

/** Legacy short-lived email-verification JWTs are scoped to verification routes only. */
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

export function requireRole(min:Role) {
  return (req:Request,res:Response,next:NextFunction)=>{
    if(!req.auth || req.auth.scope || rank[req.auth.role]<rank[min]){
      res.status(403).json({error:"forbidden"});
      return;
    }
    next();
  };
}
