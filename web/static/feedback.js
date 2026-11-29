(() => {
  const words = {
    en:{open:"Chat with Gnomos",title:"Gnomos",prompt:"What should we add or fix in Mina’s World?",type:"Pick a topic",idea:"An idea",bug:"A problem",favorite:"Something I liked",note:"Your note",hint:"Keep it about the game. You don’t need to tell me your name.",code:"Family code",send:"Send to grown-up",sent:"Thanks! Your note is waiting for your grown-up.",bad:"That family code didn’t work. Try again.",retry:"Your note is still here. Try sending again.",pending:"Sending…",close:"Close",help:"How to use Gnomos",step1:"Pick a topic: an idea, a problem, or something you liked.",step2:"Write a short note about the game.",step3:"Ask your grown-up for the family code, then tap Send. They’ll read it in their inbox."},
    ja:{open:"ノモスに話す",title:"ノモス",prompt:"ミナの世界に何を足したい？直してほしいところはある？",type:"どんなお話？",idea:"アイデア",bug:"困ったこと",favorite:"好きだったこと",note:"ノモスへのメモ",hint:"ゲームのお話だけで大丈夫。名前は書かなくていいよ。",code:"家族のコード",send:"おうちの人に送る",sent:"ありがとう！おうちの人がメモを読めるようになったよ。",bad:"コードがちがうみたい。もう一度入れてね。",retry:"メモは残っているよ。もう一度送ってみてね。",pending:"送っているよ…",close:"とじる",help:"ノモスのつかいかた",step1:"アイデア、困ったこと、好きだったことからえらんでね。",step2:"ゲームについて、短いメモを書こう。",step3:"おうちの人に家族のコードを聞いて、送ってね。"}
  };
  const launch = document.createElement("button");
  launch.className = "feedback-button";
  launch.type = "button";
  launch.innerHTML = '<img src="/gnomos.png" alt=""><span class="feedback-badge" aria-hidden="true">?</span>';
  launch.setAttribute("aria-controls","gnomos-chat");
  launch.setAttribute("aria-expanded","false");
  const panel = document.createElement("dialog");
  panel.className = "feedback-panel";
  panel.id = "gnomos-chat";
  panel.setAttribute("aria-labelledby","gnomos-title");
  panel.innerHTML = '<div class="feedback-header"><img src="/gnomos.png" alt=""><h2 id="gnomos-title"></h2><button type="button" class="feedback-close">×</button></div><p class="bubble"></p><details class="feedback-help"><summary></summary><ol><li></li><li></li><li></li></ol></details><form><fieldset><legend></legend><div class="feedback-options"></div></fieldset><label for="gnomos-note"></label><textarea id="gnomos-note" maxlength="600" rows="3" required></textarea><small></small><label for="gnomos-code"></label><input id="gnomos-code" type="password" required autocomplete="off" autocapitalize="off" spellcheck="false"><div class="feedback-bottom"><button type="submit"></button><button type="button" class="feedback-language"></button></div><p class="feedback-status" role="status"></p></form>';
  document.body.append(launch,panel);
  const read = (key) => {try{return sessionStorage.getItem(key)}catch{return null}};
  const write = (key,value) => {try{sessionStorage.setItem(key,value)}catch{}};
  let locale = read("gnomos-locale") || (navigator.language.startsWith("ja")?"ja":"en");
  let category = "idea";
  let pendingId = null;
  const $ = (selector) => panel.querySelector(selector);
  const note = $("#gnomos-note");
  const code = $("#gnomos-code");
  const send = $("button[type=submit]");
  const status = $(".feedback-status");
  const categories = Object.fromEntries(["idea","bug","favorite"].map(key=>{
    const button=document.createElement("button");
    button.type="button";
    button.addEventListener("click",()=>{category=key;pendingId=null;render()});
    $(".feedback-options").append(button);
    return [key,button];
  }));
  function render(){
    const t=words[locale];
    panel.lang=locale;
    launch.setAttribute("aria-label",t.open);
    launch.title=t.open;
    $(".feedback-help summary").textContent=t.help;
    $(".feedback-help li:nth-child(1)").textContent=t.step1;
    $(".feedback-help li:nth-child(2)").textContent=t.step2;
    $(".feedback-help li:nth-child(3)").textContent=t.step3;
    $("#gnomos-title").textContent=t.title;
    $(".feedback-close").setAttribute("aria-label",t.close);
    $(".bubble").textContent=t.prompt;
    $("legend").textContent=t.type;
    $("label[for=gnomos-note]").textContent=t.note;
    $("label[for=gnomos-code]").textContent=t.code;
    $("small").textContent=t.hint;
    send.textContent=t.send;
    $(".feedback-language").textContent=locale==="ja"?"English":"日本語";
    for(const [key,button] of Object.entries(categories)){
      button.textContent=t[key];
      button.setAttribute("aria-pressed",String(key===category));
    }
  }
  $(".feedback-language").onclick=()=>{locale=locale==="ja"?"en":"ja";write("gnomos-locale",locale);render()};
  $(".feedback-close").onclick=()=>panel.close();
  launch.onclick=()=>{
    if(panel.open){panel.close();return}
    code.value=read("gnomos-family")||"";
    $(".feedback-help").open=!read("gnomos-tutorial-seen");
    write("gnomos-tutorial-seen","yes");
    panel.show();
    launch.setAttribute("aria-expanded","true");
    $(".feedback-close").focus({preventScroll:true});
  };
  panel.addEventListener("close",()=>{
    launch.setAttribute("aria-expanded","false");
    launch.focus({preventScroll:true});
  });
  panel.addEventListener("keydown",event=>{
    if(event.key==="Escape"){event.preventDefault();panel.close()}
    event.stopPropagation();
  });
  note.addEventListener("input",()=>{pendingId=null;status.textContent=""});
  $("form").addEventListener("submit",async event=>{
    event.preventDefault();
    const message=note.value.trim(), familyCode=code.value.trim();
    if(!message || !familyCode || send.disabled)return;
    const id=pendingId ||= crypto.randomUUID();
    const t=words[locale];
    const form=$("form");
    const controls=[...form.elements];
    controls.forEach(control=>{control.disabled=true});
    status.textContent=t.pending;
    try{
      const response=await fetch("/api/feedback",{method:"POST",headers:{"Content-Type":"application/json",Authorization:"Bearer "+familyCode},body:JSON.stringify({id,category,message})});
      if(response.status===401){status.textContent=t.bad;return}
      if(!response.ok)throw Error();
      write("gnomos-family",familyCode);
      note.value="";
      pendingId=null;
      status.textContent=t.sent;
    }catch{status.textContent=t.retry}
    finally{controls.forEach(control=>{control.disabled=false})}
  });
  render();
})();
