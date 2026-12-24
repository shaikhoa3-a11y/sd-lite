import "dotenv/config";
function required(name:string){const v=process.env[name];if(!v)throw new Error(`Missing environment variable: ${name}`);return v;}
export const config={port:Number(process.env.PORT||3000),databaseUrl:required("DATABASE_URL"),jwtSecret:required("JWT_SECRET"),corsOrigin:process.env.CORS_ORIGIN||"http://localhost:5173",nodeEnv:process.env.NODE_ENV||"development"};