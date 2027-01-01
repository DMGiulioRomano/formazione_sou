const {chromium}=require('/opt/node22/lib/node_modules/playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();for(const v of ['10.9.1','11.4.1']){const p=await b.newPage();await p.setContent('<div id=a></div>');await p.addScriptTag({path:`m${v}/node_modules/mermaid/dist/mermaid.min.js`});
for(const i of [1,2]){const t=fs.readFileSync(`d${i}.mmd`,'utf8');const r=await p.evaluate(async([t,i])=>{mermaid.initialize({startOnLoad:false});try{const {svg}=await mermaid.render('x'+i,t);document.getElementById('a').innerHTML=svg;return 'ok '+svg.length+' '+document.getElementById('a').innerText.replace(/\s+/g,' ').slice(0,400)}catch(e){return 'ERR '+e.message}},[t,i]);console.log(v,i,r);await p.screenshot({path:`s${v}-${i}.png`})}}
await b.close()})()
