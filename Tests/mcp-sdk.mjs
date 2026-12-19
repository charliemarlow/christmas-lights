// Optional integration check. Copy beside an isolated install of the two SDKs.
// No account, model request, personal client config or network connection is used.
import { Client as V1 } from "@modelcontextprotocol/sdk/client/index.js"
import { StdioClientTransport as S1 } from "@modelcontextprotocol/sdk/client/stdio.js"
import { Client as V2 } from "@modelcontextprotocol/client"
import { StdioClientTransport as S2 } from "@modelcontextprotocol/client/stdio"
import { mkdtempSync, rmSync } from "node:fs"
import { tmpdir } from "node:os"
import { isAbsolute, join } from "node:path"
import assert from "node:assert/strict"

const cli = process.argv[2]
assert(isAbsolute(cli))
for(const [name,Client,Transport,mode] of [
  ["SDK 1.x",V1,S1,null],["SDK 2.x with initialize",V2,S2,"legacy"],
  ["SDK 2.x with discovery",V2,S2,{pin:"2026-07-28"}],["SDK 2.x automatic",V2,S2,"auto"]
]) {
  const root = mkdtempSync(join(tmpdir(),"lights-mcp-sdk-"))
  const transport = new Transport({command:cli,args:["mcp","--allow-edits"],
                                   env:{CHRISTMAS_LIGHTS_HOME:join(root,"settings")}})
  const client = new Client({name:"christmas-lights-integration",version:"1.0.0"},
                            mode?{versionNegotiation:{mode}}:{})
  try {
    await client.connect(transport)
    assert.equal(client.getServerVersion().name,"christmas-lights")
    if(mode && mode!=="legacy")assert(client.getDiscoverResult().supportedVersions.includes("2026-07-28"))
    const tools = await client.listTools()
    assert.equal(tools.tools.length,9)
    const call = async(name,args={})=>{
      const r=await client.callTool({name:"lights_"+name,arguments:args})
      assert(!r.isError,r.content[0]?.text)
      const value=JSON.parse(r.content[0].text)
      assert.deepEqual(value,r.structuredContent)
      if(name==="preview"||name==="album"||name==="filmstrip"||name==="compatibility") {
        const pic=Buffer.from(r.content[1].data,"base64")
        assert.equal(pic.readUInt32BE(0),0x89504e47)
        assert.equal(r.content[1].mimeType,"image/png")
      }
      return value
    }
    const before=await call("inspect")
    assert.equal(before.settings.hearth,false)
    const pair=await call("compatibility",{version:"2.0",pack:"north-pole"})
    assert(pair.nonDefaultOmissions.includes("village"))
    assert.equal(pair.ticket,undefined)
    const proof=await call("filmstrip",{pack:"first-wish",seconds:2,duration:4})
    assert.deepEqual(proof.times,[2,4,6])
    assert.equal(proof.ticket,undefined)
    const sky=await call("preview",{layers:{celestial:"borealis"},settings:{moonPhase:0.8}})
    assert(sky.settings.aurora && sky.settings.moon)
    assert.equal(sky.settings.moonPhase,0.8)
    assert(!("skyOverlay" in sky.settings))
    const train=await call("preview",{layers:{railway:"gingerbread-local"},settings:{trainCars:2},seconds:3.25})
    assert(train.settings.railway && train.settings.trainDirection==="Westbound")
    assert.equal(train.settings.trainCars,2)
    const menu=await call("packs")
    assert(menu.layers.some(r=>r.id==="glass" && r.keys.includes("bulbPath")))
    const layers={glass:"carillon",village:"bell-street",weather:"winter-gale"}
    const mix=await call("preview",{layers,settings:{snowWind:18},seconds:5})
    assert.equal(mix.settings.snowWind,18)
    assert.equal(mix.settings.village,true)
    assert.equal(Object.keys(mix.sources).length,3)
    const mixed=await call("apply",{ticket:mix.ticket})
    assert.equal((await call("inspect")).settings.snowWind,18)
    await call("undo",{revision:mixed.revision})
    const strip=await call("filmstrip",{layers})
    assert.deepEqual(strip.sources,mix.sources)
    const reverted=await call("inspect")
    assert.deepEqual(reverted.settings,before.settings)
    const plan=await call("preview",{pack:"hickory-house",seconds:2})
    assert.equal(plan.settings.hearth,true)
    assert.equal((await call("inspect")).revision,reverted.revision)
    const applied=await call("apply",{ticket:plan.ticket})
    assert.equal((await call("inspect")).settings.hearth,true)
    await call("undo",{revision:applied.revision})
    assert.deepEqual((await call("inspect")).settings,before.settings)
    await call("album",{version:"2.1"})
    assert.equal((await call("album",{page:1})).versions.length,6)
    console.log("PASS",name,"list, inspect, mixed previews, native PNGs, apply and undo")
  } finally {
    await client.close()
    rmSync(root,{recursive:true,force:true})
  }
}
