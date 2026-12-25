import express from "express";
import cors from "cors";
import helmet from "helmet";
import {rateLimit} from "express-rate-limit";
import {config} from "./config.js";
import {authRouter} from "./routes/auth.js";
import {socialRouter} from "./routes/social.js";
import {adminRouter} from "./routes/admin.js";
import {pool} from "./db/pool.js";
import {emailVerificationRoutes} from "./routes/email-verification.js";
import {authenticate,authenticateEmailVerification,requireRole} from "./middleware/auth.js";
import {imagekitRouter} from "./routes/imagekit.js";

const app=express();
app.disable("x-powered-by");
app.use(helmet());
app.use(cors({origin:config.corsOrigin,credentials:true}));
app.use(express.json({limit:"64kb"}));
app.use("/api/auth",rateLimit({windowMs:15*60*1000,limit:20,standardHeaders:true,legacyHeaders:false}),authRouter);
app.use("/api/social",rateLimit({windowMs:60*1000,limit:90}),socialRouter);
app.use("/api/admin",rateLimit({windowMs:60*1000,limit:120}),adminRouter);
app.use("/api/media/imagekit",rateLimit({windowMs:60*1000,limit:12,standardHeaders:true,legacyHeaders:false}),imagekitRouter);
app.use("/api",emailVerificationRoutes(pool,authenticate,authenticateEmailVerification,requireRole("owner")));
app.get("/health",async(_req,res)=>{
  try { await pool.query("SELECT 1"); res.json({ok:true,service:"zuno-api"}); }
  catch { res.status(503).json({ok:false}); }
});
app.use((err:any,_req:express.Request,res:express.Response,_next:express.NextFunction)=>{
  if(err?.name==="ZodError"){res.status(400).json({error:"validation_error",details:err.issues});return;}
  console.error(err);
  res.status(500).json({error:"internal_server_error"});
});
app.listen(config.port,()=>console.log(`ZUNO API listening on :${config.port}`));
