import fs from "node:fs"; import vm from "node:vm"; import crypto from "node:crypto";
const ROOT="D:/KarmaQuill-godot";
const htmlPath=ROOT+"/ref/karma-and-quill.html";
const html=fs.readFileSync(htmlPath,"utf8");
const hash=crypto.createHash("sha256").update(html).digest("hex");
const script=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)][0][2];
const lines=script.split("\n"); const sl=(a,b)=>lines.slice(a-1,b).join("\n");
const ctx={}; vm.createContext(ctx);
vm.runInContext(sl(7,718)+"\n;globalThis.__OUT={CONFIG,ASSETS,SVG,AUTHORS,SUB_GLYPHS,SUBS,POSTS,TASK_POOL,BADGES};",ctx,{timeout:10000});
const base=ctx.__OUT;
// extra standalone constant blocks
function tryEval(label, code, names){ try{ const c={}; vm.createContext(c); vm.runInContext(code+"\n;globalThis.__X={"+names.join(",")+"};",c,{timeout:5000}); console.log("extra ok",label,names.map(n=>n+":"+JSON.stringify(c.__X[n]).length).join(" ")); return c.__X; }catch(e){ console.log("extra FAIL",label,e.message); return {}; } }
const ex1=tryEval("ANAD_REF", sl(2414,2414), ["ANAD_REF"]);
const ex2=tryEval("upgrade/fixes", sl(2938,2963)+"\n"+sl(3084,3144), ["SPELLING_FIXES","WORDY_FIXES","POLISH_FIXES","UPGRADE_POOL"]);
const ex3=tryEval("nb_filters", sl(1711,1715), ["NB_FILTERS"]);
// REAL_DATA exact
const realLine=lines.find(l=>l.startsWith("const REAL_DATA = "));
if(!realLine) throw new Error("REAL_DATA missing");
const real=JSON.parse(realLine.replace(/^const REAL_DATA = /,"").replace(/;\s*$/,""));
const reddit=real.items.filter(x=>x.source==="Reddit").length, bluesky=real.items.filter(x=>x.source==="Bluesky").length;
if(real.items.length!==20274||reddit!==174||bluesky!==20100) throw new Error("REAL_DATA count mismatch");
fs.writeFileSync(ROOT+"/data/real_data.json", JSON.stringify(real));
// campaign stages (5)
const subOrder=["askhistorians","neutralpolitics","amitheasshole","explainlikeimfive","historymemes"];
const subBadge={askhistorians:"historian",neutralpolitics:"diplomat",amitheasshole:"judge",explainlikeimfive:"explainer",historymemes:"meme_archivist"};
const stages=subOrder.map((id,i)=>{ const s=base.SUBS[id]; const threads=base.POSTS.filter(p=>p.sub===id).map(p=>p.id); const badge=base.BADGES.find(b=>b.id===subBadge[id]); return { id, idx:i+1, name:s.name, short:s.short, tagline:s.tagline, desc:s.desc, unlockAt:s.unlock||0, badgeId:subBadge[id], badgeName:badge?badge.name:"", threads, total:threads.length, defaultMode:s.defaultMode, modes:s.modes, rules:s.rules, ruleSummary:s.ruleSummary, focus:s.focus, avoid:s.avoid, tips:s.tips }; });
// tutorial copy (from v1.5 kq15.js)
const tutorial={
  kicker:"HOW TO PLAY · 中文新手指南", title:"第一次玩，照着 4 步走",
  lead:"这是一个英文写作闯关游戏：读一个真实原帖 → 用英文写一段回复 → 系统打分 → 攒 Karma 解锁下一个社区。不考语法题，也不背单词，只要把你的观点说清楚。",
  steps:[
    {n:1,title:"打开闯关页 Campaign",desc:"左侧导航点靶心图标 Campaign。页面上方是你的虚拟猫学者人设、等级、Karma 和完成进度；下面的 3D 沙盘有 5 个社区站点，点亮的都能玩。"},
    {n:2,title:"选一关，点 Start stage",desc:"每一关是一道英文回帖题。点关卡卡片右下角的 Start stage，会直接打开写作台，并把题目贴到右侧。"},
    {n:3,title:"在 Writing Studio 写英文回复",desc:"写 100–130 词最稳（编辑器左下角会显示目标进度，写满 100 词即可）。不知道怎么写？点右侧 1-2-3 模板或短语库，句子会自动插入；草稿会自动保存。"},
    {n:4,title:"提交 Submit，拿分并解锁",desc:"点 Submit 提交，马上看到 0–100 分、逐句修改建议、Karma 和 XP。85 分以上有徽章；攒够 Karma 会解锁 r/ExplainLikeImFive 和 r/HistoryMemes。"}
  ],
  tip:"一句话记住：Campaign 选关 → Start stage 打开题目 → 写 100+ 词英文 → Submit 提交。不想闯关时：点左侧 Real threads 逛 20,000+ 条真实原帖，纯阅读、不计分，也能点开看评论。",
  foot:"小提示：主界面是英文的，已默认开启中文辅助（zhAssist）；Settings 里可以随时开关。右上角随时点 “? 怎么玩” 重新打开这份指南。",
  cta_primary:"带我去第一关（自动打开题目） →", cta_real:"先逛 Real threads", cta_close:"知道了，我自己来",
  quick_banner:{title:"第一次玩？2 分钟就能拿到第一关分数", body:"1）点「带我打第一关」→ 2）照题目写 100+ 词英文 → 3）点 Submit 看分数。不会写也能直接套用右侧模板。", cta:"带我打第一关 →", cta_help:"看 4 步图文教程"},
  onboarding:[
    {en_title:"Pick a thread",en:"Open r/AskHistorians, r/NeutralPolitics or r/AmITheAsshole — or grab a daily task on the right.",zh:"点开任意社区里的帖子，或者用右侧的 Daily task 任务。"},
    {en_title:"Write a reply in the Studio",en:"Use scaffolds, phrase banks and the live word goal. Drafts auto-save.",zh:"在 Writing Studio 写 100 词以上的英文回复；模板、短语库、实时词数都在右边，草稿会自动保存。"},
    {en_title:"Get graded & earn Karma",en:"Every piece gets a score, a revision, fixes and 3–5 phrases worth stealing.",zh:"提交后立刻拿到 0–100 分、逐句修改建议，以及 Karma 和 XP。"},
    {en_title:"Unlock more of Reddit",en:"r/ExplainLikeImFive opens at 120 Karma · r/HistoryMemes at 420. Watch your persona grow.",zh:"攒 Karma 解锁更多社区：r/ExplainLikeImFive 需要 120，r/HistoryMemes 需要 420；人设也会升级。"}
  ],
  toast_first_mission:"已打开第一关：照着右侧题目写满 100 词左右，写完点 Submit。"
};
const gameData={
  meta:{ version:"1.5.0", source_html_sha256:hash, extracted_at:new Date().toISOString(), game_threads:base.POSTS.length, real_items:real.items.length, reddit:reddit, bluesky:bluesky, stages:stages.length, task_pool:base.TASK_POOL.length, badges:base.BADGES.length, authors:Object.keys(base.AUTHORS).length },
  config:base.CONFIG, assets:base.ASSETS, authors:base.AUTHORS, sub_glyphs:base.SUB_GLYPHS, subs:base.SUBS, posts:base.POSTS, task_pool:base.TASK_POOL, badges:base.BADGES, campaign:stages, tutorial,
  svg:base.SVG, ...ex1, ...ex2, ...ex3
};
fs.writeFileSync(ROOT+"/data/game_data.json", JSON.stringify(gameData,null,1));
const manifest={ ...gameData.meta, files:{ "game_data.json":fs.statSync(ROOT+"/data/game_data.json").size, "real_data.json":fs.statSync(ROOT+"/data/real_data.json").size }, real_meta:real.meta, campaign:stages.map(s=>({id:s.id,idx:s.idx,name:s.name,unlockAt:s.unlockAt,threads:s.total,badgeId:s.badgeId})) };
fs.writeFileSync(ROOT+"/data/data_manifest.json", JSON.stringify(manifest,null,2));
console.log(JSON.stringify(manifest,null,2));
