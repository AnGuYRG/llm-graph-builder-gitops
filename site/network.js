const svg=document.querySelector('#net');
const nodes=[[265,234,25],[138,135,15],[372,96,13],[410,290,18],[200,372,14],[58,213,8],[178,55,6],[269,110,7],[473,158,8],[337,392,9],[112,327,9],[468,372,6],[53,100,5],[238,439,5],[139,251,8],[493,247,5]];
function add(tag,attrs){let el=document.createElementNS(svg.namespaceURI,tag);for(let k in attrs)el.setAttribute(k,attrs[k]);svg.append(el)}
nodes.forEach(([x,y],i)=>nodes.slice(0,i).forEach(([a,b])=>{if(Math.hypot(x-a,y-b)<191)add('line',{x1:x,y1:y,x2:a,y2:b,stroke:'#74bfd7',opacity:.42})}));
nodes.forEach(([cx,cy,r],i)=>{let fill=['#59ebc6','#79acff','#af9cff'][i%3];for(let k of [2,1.38,1])add('circle',{cx,cy,r:r*k,fill,opacity:k==1?1:.12});add('circle',{cx,cy,r:r*.49,fill:'#122439'})});
