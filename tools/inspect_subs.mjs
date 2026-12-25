import fs from "node:fs"; import vm from "node:vm";
const html=fs.readFileSync("D:/KarmaQuill-godot/ref/karma-and-quill.html","utf8");
const script=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)][0][2]; const lines=script.split("\n");
const sl=(a,b)=>lines.slice(a-1,b).join("\n");
const ctx={}; vm.createContext(ctx); vm.runInContext(sl(7,718)+";globalThis.__OUT={SUBS,POSTS,TASK_POOL,BADGES,AUTHORS,SUB_GLYPHS};",ctx);
const s=ctx.__OUT.SUBS;
for(const id of Object.keys(s)){ console.log("=== SUB",id,"keys",Object.keys(s[id])); const v=s[id]; for(const k of Object.keys(v)){ const x=v[k]; console.log(" ",k, Array.isArray(x)?`arr[${x.length}] `+JSON.stringify(x).slice(0,240): typeof x==='object'?JSON.stringify(x).slice(0,240): String(x).slice(0,240)); } }
console.log("\n=== campModel ===\n"+sl(1741,1880));
