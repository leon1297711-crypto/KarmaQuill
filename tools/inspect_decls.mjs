import fs from "node:fs";
const html=fs.readFileSync("D:/KarmaQuill-godot/ref/karma-and-quill.html","utf8");
const script=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)][0][2];
const lines=script.split("\n");
console.log("lines",lines.length,"chars",script.length);
const decl=[];
for(let i=0;i<lines.length;i++){
  const ln=lines[i];
  if(/^(?:const|let|var|async function|function|class|window\.[A-Za-z_$]+\s*=|\/\*\s*[=#-])/.test(ln)) decl.push([i+1, ln.slice(0,180)]);
}
console.log("decls",decl.length);
for(const [n,l] of decl) console.log(String(n).padStart(5),l);
