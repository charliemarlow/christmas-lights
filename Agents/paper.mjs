// Standalone authoring helpers. This file is optional. Packs consist of JSON only.
// In JavaScript, import the exported helpers from "./paper.mjs".
const required = ["plugin","name","seconds","size","anchor","interpolation","copies","frames","layers"]
const poseLimits = [[0,1],[-.25,1.25],[-.25,1.25],[.1,2],[-1080,1080],[0,1]]
function check(ok,where,expected) {
  if (!ok) throw new RangeError(where+" needs "+expected)
}
function object(value,where,keys) {
  check(value && typeof value === "object" && !Array.isArray(value),where,"an object")
  check(Object.keys(value).length===keys.length && keys.every(key=>Object.hasOwn(value,key)),where,"only "+keys.join(", "))
}
function list(array,low,high,where) {
  check(Array.isArray(array)&&array.length>=low&&array.length<=high,where,low+"–"+high+" items")
}
function number(value,lo,hi,where) {
  check(Number.isFinite(value)&&value>=lo&&value<=hi,where,"a finite number in "+lo+"–"+hi)
}
function utf8Length(str){
  let size=0
  for(const letter of str){
    const p=letter.codePointAt(0)
    size+=p<128 ? 1 : p<2048 ? 2 : p<65536 ? 3 : 4
  }
  return size
}

/** Check the appearance plugin portion of an object before handing it to lights. */
export function validatePaper(items) {
  list(items,0,8,"ornaments")
  const names=new Set()
  let copies=0, segments=0
  for (const [i,d] of items.entries()) {
    const where="ornaments["+i+"]"
    object(d,where,required)
    check(d.plugin==="paper/1",where+".plugin","paper/1")
    check(typeof d.name==="string"&&[...d.name].length>=1&&[...d.name].length<=40&&
          !/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e]/u.test(d.name)&&
          !names.has(d.name.normalize("NFC")),where+".name","a unique printable name, 1–40 characters")
    names.add(d.name.normalize("NFC"))
    check(["linear","smooth"].includes(d.interpolation),where+".interpolation","linear or smooth")
    check(["screen","snow"].includes(d.anchor),where+".anchor","screen or snow")
    number(d.size,8,144,where+".size")
    number(d.seconds,2,300,where+".seconds")
    number(d.copies,1,12,where+".copies")
    copies+=d.copies
    check(Number.isInteger(d.copies)&&copies<=48,where+".copies","integer copies and a total at most 48")
    list(d.layers,1,12,where+".layers")
    for (const [j,shape] of d.layers.entries()) {
      const layer=where+".layers["+j+"]"
      object(shape,layer,["fill","path"])
      check(typeof shape.fill==="string"&&/^#[a-fA-F0-9]{6}$/u.test(shape.fill)&&shape.fill.length===7,layer+".fill","#RRGGBB")
      list(shape.path,3,32,layer+".path")
      segments+=shape.path.length
      check(segments<=384,layer+".path","at most 384 total segments")
      for(const [k,pt] of shape.path.entries()){
        const point=layer+".path["+k+"]"
        check(Array.isArray(pt)&&(k===0?[2]:[2,4,6]).includes(pt.length),point,"a first point or segment of 2, 4 or 6 numbers")
        for(const v of pt)number(v,-1,1,point)
      }
    }
    list(d.frames,2,16,where+".frames")
    let last=-1
    for(const [k,row] of d.frames.entries()){
      const frame=where+".frames["+k+"]"
      list(row,6,6,frame)
      row.forEach((v,n)=>number(v,...poseLimits[n],frame+"["+n+"]"))
      check(k===0?row[0]===0:row[0]>last,frame,"strictly increasing times beginning at zero")
      last=row[0]
    }
    check(last===1,where+".frames","an ending time of one")
  }
  const bytes=utf8Length(JSON.stringify(items))
  check(bytes<=49152,"ornaments","at most 48 KiB")
  return {designs:items.length,copies,segments,bytes}
}

/** Return [fraction,x,y,scale,angle,opacity] at local time, before the snow height offset. */
export function poseAt(design,seconds,copy=0) {
  number(seconds,0,Number.MAX_SAFE_INTEGER,"seconds")
  check(Number.isInteger(copy)&&copy>=0&&copy<design.copies,"copy","an existing zero-based copy")
  const u=(seconds/design.seconds+copy/design.copies)%1
  const right=design.frames.findIndex((row,index)=>index>0&&row[0]>=u)
  const a=design.frames[right-1], b=design.frames[right]
  let s=(u-a[0])/(b[0]-a[0])
  if(design.interpolation==="smooth")s=s*s*(3-2*s)
  return a.map((v,i)=>i===0 ? u : v+(b[i]-v)*s)
}

/** Construct a plugin from a design with optional defaults for common fields. */
export function paperDesign({name, layers, frames, size=48, seconds=12, copies=1, anchor="screen", interpolation="smooth"}) {
  const result={plugin:"paper/1", name, layers, frames, size, seconds, copies, anchor, interpolation}
  validatePaper([result])
  return result
}

/** Construct a pack document. The native CLI validates the complete envelope and settings. */
export function paperPack({id,name,note="",settings={},ornaments}) {
  validatePaper(ornaments)
  return {format:1,id,name,note,settings:{...settings,ornaments}}
}
