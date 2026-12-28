// 入り口の画面: 記録した本物の答えを、; を押すたびに 1 つずつ出す
(function(){
  var t=document.querySelector('.term'); if(t){
    var tabs=[].slice.call(t.querySelectorAll('[role=tab]')),pre=t.querySelector('pre'),b=t.querySelector('.press button'),say=t.querySelector('.press span');
    var data=JSON.parse(document.getElementById('kiroku').textContent),cur=0,step=0;
    function esc(s){return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/^(\?- .*)$/gm,'<b>$1</b>');}
    function draw(){
      var p=data[cur].parts,end=step>=p.length-1;
      pre.innerHTML=esc(p.slice(0,step+1).join(' ;\n'));
      b.hidden=p.length<2; b.textContent=end?'はじめから':';'; b.className=end?'again':''; b.setAttribute('aria-label',end?'はじめから見る':'つぎの答えを出す');
      say.textContent=p.length<2?data[cur].note:end?'答えは、これで全部です。':'押すと、つぎの答えをさがします。';
      tabs.forEach(function(x,i){x.setAttribute('aria-selected',i===cur);x.tabIndex=i===cur?0:-1;});
    }
    b.addEventListener('click',function(){step=step>=data[cur].parts.length-1?0:step+1;draw();});
    tabs.forEach(function(x,i){x.addEventListener('click',function(){cur=i;step=0;draw();});
      x.addEventListener('keydown',function(e){var d=e.key==='ArrowRight'?1:e.key==='ArrowLeft'?-1:0;if(d){cur=(i+d+tabs.length)%tabs.length;step=0;draw();tabs[cur].focus();}});});
    t.querySelector('.tabs').hidden=false; t.querySelector('.press').hidden=false; draw();
  }
  // 述語の一覧をしぼる
  var f=document.getElementById('sagasu'); if(f){
    f.closest('.find').hidden=false;
    var out=document.getElementById('kazu');
    f.addEventListener('input',function(){
      var q=f.value.trim().toLowerCase(),n=0;
      document.querySelectorAll('article .scroll').forEach(function(s){
        var any=false;
        s.querySelectorAll('tbody tr').forEach(function(r){var ok=!q||r.textContent.toLowerCase().indexOf(q)>=0;r.hidden=!ok;if(ok){any=true;n++;}});
        s.hidden=!any; var h=s.previousElementSibling; while(h&&!/^H2$/.test(h.tagName)&&!h.classList.contains('scroll')){h.hidden=!!q&&!any;h=h.previousElementSibling;} if(h&&h.tagName==='H2')h.hidden=!any;
      });
      out.textContent=q?(n?n+' 行見つかりました':'見つかりません。つづりを短くして試してください'):'';
    });
  }
})();
