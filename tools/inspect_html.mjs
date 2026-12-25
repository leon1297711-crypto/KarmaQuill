import fs from "node:fs";
const html = fs.readFileSync("D:/KarmaQuill-godot/ref/karma-and-quill.html","utf8");
console.log("len", html.length);
const tags=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)];
tags.forEach((m,i)=>console.log("script",i,"attrs",m[1].trim().slice(0,120),"len",m[2].length,"start",m.index));
const styles=[...html.matchAll(/<style([^>]*)>([\s\S]*?)<\/style>/gi)];
styles.forEach((m,i)=>console.log("style",i,"len",m[2].length,"start",m.index));
for (const key of ["const REAL_POSTS","REAL_POSTS =","const REAL_DATA","real_threads","const STAGES","campaign","const CONFIG","const PROMPTS","const BADGES","const POSTS","const THREADS","const MISSIONS","const COMMUNITIES","const MODES","const WORD_CARDS","const MISTAKES","localStorage","function grade","function render","KQ_DATA"]) {
  let idx=html.indexOf(key); console.log("KEY",JSON.stringify(key),idx);
}
