// Exercise the authoring helper through the installed native command.
import {mkdtempSync,rmSync,writeFileSync,readFileSync} from "node:fs"
import {execFileSync} from "node:child_process"
import {tmpdir} from "node:os"
import {join,resolve} from "node:path"
import assert from "node:assert/strict"
import {paperDesign,paperPack,poseAt} from "../Agents/paper.mjs"

const cli=resolve(process.argv[2]||"build/release/Christmas Lights.app/Contents/MacOS/lights")
const dir=mkdtempSync(join(tmpdir(),"paper-studio-"))
const run=(...args)=>JSON.parse(execFileSync(cli,args,{env:{...process.env,
  CHRISTMAS_LIGHTS_HOME:join(dir,"profile")},encoding:"utf8",timeout:15000}))
try {
  const path=join(dir,"example.json")
  run("plugin","new","paper/1","sapphire-kite",path)
  const starter=JSON.parse(readFileSync(path,"utf8")).settings.ornaments[0]
  starter.layers[1].fill="#B2F7FB"
  starter.layers[0].fill="#1976D9"
  const design=paperDesign({...starter,seconds:10,copies:4,interpolation:"smooth"})
  const doc=paperPack({id:"sapphire-kite",name:"Sapphire Kite",ornaments:[design]})
  const file=join(dir,"kit.json")
  writeFileSync(file,JSON.stringify(doc))
  assert(run("pack","validate",file).ok)
  let poses=0
  for(const t of [0,0.11,0.2,1.6,3.21,4,5.5,7.8,9.999,10,13.2,45678.5]){
    const result=run("plugin","sample",file,"--at",String(t))
    assert.equal(result.poses.length,4)
    for(const [i,p] of result.poses.entries()) {
      const expected=poseAt(design,t,i)
      const actual=[p.phase,p.x,p.y,p.scale,p.degrees,p.opacity]
      assert(actual.every((v,j)=>Math.abs(v-expected[j])<1e-8))
      poses++
    }
  }
  const original=run("inspect")
  assert(run("pack","install",file).installed)
  const image=join(dir,"first.png")
  run("preview",image,"--pack","sapphire-kite","--at","5.5")
  assert.equal(readFileSync(image).readUInt32BE(0),0x89504e47)
  assert.equal(run("inspect").revision,original.revision)
  const saved=run("pack","apply","sapphire-kite","--if-match",original.revision)
  assert.deepEqual(run("get","ornaments").value,[design])
  run("rollback","--if-match",saved.revision)
  assert.deepEqual(run("inspect").settings,original.settings)
  console.log("PASS",poses,"native poses match JS, custom pack install, rendering, application and restore")
} finally {rmSync(dir,{recursive:true,force:true})}
