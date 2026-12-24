import type {Request,Response,NextFunction} from "express"; import jwt from "jsonwebtoken"; import {config} from "../config.js";
export type Role="user"|"support"|"moderator"|"admin"|"owner";
declare global {namespace Express {interface Request {auth?:{userId:string;role:Role}}}}
export function authenticate(req:Request,res:Response,next:NextFunction){const h=req.header("authorization");if(!h?.startsWith("Bearer ")){res.status(401).json({error:"unauthorized"});return;}try{req.auth=jwt.verify(h.slice(7),config.jwtSecret) as {userId:string;role:Role};next();}catch{res.status(401).json({error:"invalid_token"});}}
const rank:Record<Role,number>={user:0,support:1,moderator:2,admin:3,owner:4};
export function requireRole(min:Role){return (req:Request,res:Response,next:NextFunction)=>{if(!req.auth||rank[req.auth.role]<rank[min]){res.status(403).json({error:"forbidden"});return;}next();};}