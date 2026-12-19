import {readFileSync} from "node:fs"
import {paperPack,validatePaper} from "./paper.mjs"

// Run in a source checkout with Node, from any working directory.
// Prints data to stdout. The application never loads or executes this file.
const getScene = id=>JSON.parse(readFileSync(new URL("../Packs/"+id+".json",import.meta.url),"utf8")).settings
const ridge=getScene("red-visitor")
const [bird]=ridge.ornaments
const [moon,star]=getScene("honeymoon").ornaments
bird.size=119
bird.frames=bird.frames.map(row=>{
  const [t,x,y,scale,angle,opacity]=row
  return [t,x,Math.min(0.72,y*1.10+0.046),scale,angle,opacity]
})
moon.size=83
moon.frames=moon.frames.map(([t,x,y,...rest])=>[t,0.255,y-0.018,...rest])
star.seconds=6.1
star.copies=2
star.size=66
star.frames=star.frames.map(([t,x,y,...rest])=>[t,0.48+x*0.60,y+0.112,...rest])
const ornaments=[moon,bird,star]
validatePaper(ornaments)
const pack=paperPack({id:"first-wish",name:"The First Wish",
  note:"Follow a paper cardinal through a shower of falling stars.",
  settings:{...ridge,skyTop:"#151C39",skyBottom:"#BE6172",starCount:100,
            bulbPalette:["#FFDE98","#FFFAD2","#DB4944","#89D6CE"],treeHeight:72,forestDensity:34,
            snowFlakeSize:1.12,snowDensity:1.35,
            village:true,villageCenter:0.296,villageSpan:0.375,villageScale:0.85,villageCount:2,
            villageChapel:false,carolers:2,windowColor:"#FFCF86",chimneySmoke:0.32,
            villageWalls:["#A7474D","#885156"],villageRoof:"#563248"},
  ornaments})
process.stdout.write(JSON.stringify(pack,null,2)+"\n")
