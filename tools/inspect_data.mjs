import fs from "node:fs"; import vm from "node:vm";
const html=fs.readFileSync("D:/KarmaQuill-godot/ref/karma-and-quill.html","utf8");
const script=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)][0][2];
const lines=script.split("\n");
const block=lines.slice(6,718).join("\n");
const ctx={}; vm.createContext(ctx); vm.runInContext(block+"\n;globalThis.__OUT={CONFIG,ASSETS,SVG,AUTHORS,SUB_GLYPHS,SUBS,POSTS,TASK_POOL,BADGES};",ctx,{timeout:5000});
const o=ctx.__OUT;
for(const k of Object.keys(o)){ const v=o[k]; console.log(k, Array.isArray(v)?("array "+v.length):(v&&typeof v==='object'?("obj "+Object.keys(v).length):typeof v), JSON.stringify(v).length); }
console.log("SUBS keys",Object.keys(o.SUBS)); console.log("CONFIG",JSON.stringify(o.CONFIG)); console.log("ASSETS keys",Object.keys(o.ASSETS)); for(const k of Object.keys(o.ASSETS)){ console.log(" ASSET",k,JSON.stringify(o.ASSETS[k]).slice(0,200)); }
console.log("POSTS sample keys",Object.keys(o.POSTS[0])); console.log("POSTS ids",o.POSTS.map(p=>p.id).join(','));
console.log("BADGES",JSON.stringify(o.BADGES).slice(0,600));
console.log("TASK_POOL sample",JSON.stringify(o.TASK_POOL[0]));
