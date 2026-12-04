(() => {
  const $=id=>document.getElementById(id);
  const status=$("review-status"), approve=$("approve");
  let secret="",items=[],busy=false;
  const selected=new Set();
  const topics={idea:"Idea",bug:"Problem",favorite:"Favorite"};
  function update(){approve.textContent=selected.size?"Approve "+selected.size:"Approve selected";approve.disabled=busy||!selected.size}
  function render(){
    $("pending").replaceChildren();$("approved").replaceChildren();
    for(const item of items){
      const row=document.createElement("li");
      const name=document.createElement("label");
      if(item.status!=="approved"){
        const box=document.createElement("input");
        box.type="checkbox";
        box.checked=selected.has(item.id);
        box.onchange=()=>{
          if(box.checked&&selected.size>=50){box.checked=false;status.textContent="Approve up to 50 notes at once.";return}
          if(box.checked)selected.add(item.id);else selected.delete(item.id);
          update();
        };
        name.append(box);
      }
      name.append(" "+(topics[item.category]||"Feedback")+" · "+new Date(item.createdAt).toLocaleString());
      const note=document.createElement("p");
      note.textContent=item.message;
      row.append(name,note);
      $(item.status).append(row);
    }
    for(const [id,message] of [["pending","No pending notes"],["approved","No approved notes"]]){
      if(!$(id).children.length){const row=document.createElement("li");row.textContent=message;$(id).append(row)}
    }
    update();
  }
  async function request(action,body){
    const result=await fetch("/api/feedback?action="+action,{method:body?"POST":"GET",headers:{Authorization:"Bearer "+secret,"Content-Type":"application/json"},body:body?JSON.stringify(body):undefined});
    if(result.status===401)throw Error("The review code didn’t work.");
    if(!result.ok)throw Error("The inbox is temporarily unavailable. Try again.");
    return result.json();
  }
  async function load(message="Inbox updated."){
    const data=await request("review");
    items=data.items;selected.clear();
    $("inbox").hidden=$("archive").hidden=false;
    render();status.textContent=message;
  }
  $("login").onsubmit=async event=>{
    event.preventDefault();
    if(busy)return;
    busy=true;
    secret=$("review-code").value.trim();
    try{await load();$("review-code").value=""}
    catch(error){status.textContent=error.message;$("inbox").hidden=$("archive").hidden=true;secret=""}
    finally{busy=false;update()}
  };
  $("refresh").onclick=async()=>{if(busy)return;try{await load()}catch(error){status.textContent=error.message}};
  $("select").onclick=()=>{
    if(busy)return;
    selected.clear();
    items.filter(item=>item.status==="pending").slice(0,50).forEach(item=>selected.add(item.id));
    render();
  };
  approve.onclick=async()=>{
    if(busy||!selected.size)return;
    busy=true;update();
    try{const result=await request("approve",{ids:[...selected]});await load("Approved "+result.approved+" note(s).")}
    catch(error){status.textContent=error.message}
    finally{busy=false;update()}
  };
})();
