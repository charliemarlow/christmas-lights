#!/usr/bin/env node
import { readFileSync } from "node:fs"
import { validatePaper, poseAt, paperDesign, paperPack } from "../Agents/paper.mjs"

function verifyPaper(bird,moon,star) {
  let checks=0
  function verify(condition,label){if(!condition)throw new Error(label);checks++}
  function equal(a,b){return Math.abs(a-b)<1e-7}
  const designs=[bird,moon,star]
  const summary=validatePaper(designs)
  verify(summary.copies===5&&summary.segments===102,"Example composition")
  for(const d of designs){
    for(const [t,...frame] of d.frames.slice(0,-1)){
      const actual=poseAt(d,t*d.seconds)
      verify(frame.every((v,i)=>equal(v,actual[i+1])),"Pose at "+t)
    }
    for(let i=0;i<576;i++) {
      const t=i/18
      const k=i%d.copies
      const pose=poseAt(d,t,k)
      const repeated=poseAt(d,t+d.seconds,k)
      verify(pose.slice(1).every((v,i)=>equal(v,repeated[i+1])),"Repeat loop at "+i)
      verify(pose.every(Number.isFinite)&&pose[5]>=0&&pose[5]<=1,"Finite and bounded interpolation")
    }
  }
  const clone=x=>JSON.parse(JSON.stringify(x))
  const invalid=[
    d=>d[0].plugin="paper/2", d=>d[0].url="https://invalid.example",d=>delete d[0].name,
    d=>d[0].name="bad\nname",d=>d.push(clone(d[0])),
    d=>d[0].copies=1.5,d=>d[0].copies=13,d=>d[0].copies=0,d=>d[0].copies="2",
    d=>d[0].size=145,d=>d[0].seconds=.1,d=>d[0].seconds=Infinity,
    d=>d[0].anchor="desktop",d=>d[0].interpolation="script",
    d=>d[0].layers[0].fill="#abccdef",d=>d[0].layers[0].fill="pink",
    d=>d[0].layers[0].path[0]=[1,0,0,0],d=>d[0].layers[0].path[1]=[1,0,1],
    d=>d[0].layers[1].path[1][0]=-4,d=>d[0].layers[0].path[2][0]=NaN,
    d=>d[0].layers[0].image="file:///ignored",d=>d[0].layers=[],
    d=>d[0].frames=[],d=>d[0].frames[0][0]=.4,d=>d[0].frames[1][0]=0,
    d=>d[0].frames.at(-1)[0]=.99,d=>d[0].frames[0][1]=1.3,d=>d[0].frames[0][3]=2.01,
    d=>d[0].frames[1][4]=-1081,d=>d[0].frames[1][5]=true,d=>d[0].frames[0].pop(),
    d=>d.push(...Array.from({length:6},(_,j)=>({...bird,name:"other"+j}))),
    d=>d.splice(0,1,...Array.from({length:5},(_,j)=>({...moon,copies:12,name:"copy"+j}))),
    d=>d.splice(0,3,...Array.from({length:7},(_,j)=>({...bird,name:"heavy"+j})))
  ]
  for (const attack of invalid) {
    const value=clone(designs)
    attack(value)
    let failed=false
    try {validatePaper(value)}catch(e){failed=e instanceof RangeError}
    verify(failed,"Invalid document accepted by authoring tool "+attack)
  }
  verify(JSON.stringify(paperDesign(bird).layers)===JSON.stringify(bird.layers),"Construction")
  const pack=paperPack({name:"Example",id:"test-paper",ornaments:designs})
  verify(pack.format===1&&pack.settings.ornaments.length===3,"Pack format")
  return {checks,invalid:invalid.length,examples:summary}
}

const ornaments=name=>JSON.parse(readFileSync(new URL("../Packs/"+name+".json",import.meta.url),"utf8")).settings.ornaments
const result=verifyPaper(...ornaments("red-visitor"), ...ornaments("honeymoon"))
console.log("Passed",result.checks,"authoring checks, including",result.invalid,"invalid examples.")
