import {readFile} from "node:fs/promises"; import {pool} from "./pool.js";
const sql=await readFile(new URL("../../database/001_init.sql",import.meta.url),"utf8");
try{await pool.query(sql);console.log("Database migration 001 applied.");}finally{await pool.end();}