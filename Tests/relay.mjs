import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const source=readFileSync('relay/cloudflare-worker.js','utf8')
const worker=(await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'))).default
const env={RELAY_TOKEN:crypto.randomUUID(),GEMINI_API_KEY:crypto.randomUUID()}
const req=(snippet,authorization=true)=>new Request('https://example.invalid',{method:'POST',headers:authorization?{Authorization:'Bearer '+env.RELAY_TOKEN}:{},body:JSON.stringify({snippet,language:'Telugu'})})
let calls=0
global.fetch=async(url,options)=>{
 calls++
 assert(!url.includes(env.GEMINI_API_KEY))
 assert.equal(options.headers['x-goog-api-key'],env.GEMINI_API_KEY)
 if(calls===1)return new Response(null,{status:429})
 if(url.endsWith('/models'))return Response.json({models:[{name:'models/flash-test',supportedGenerationMethods:['generateContent']}]})
 assert(options.body.includes('Translate to Telugu'))
 return Response.json({candidates:[{content:{parts:[{text:'hello'}]}}]})
}
assert.equal((await worker.fetch(req('hello',false),env)).status,401)
assert.equal((await worker.fetch(req('1234'),env)).status,400)
assert.equal(calls,0)
assert.equal((await worker.fetch(req('hello'),env)).status,429)
assert.equal(calls,1)
assert.equal((await (await worker.fetch(req('hello'),env)).json()).text,'hello')
assert.equal(calls,3)
console.log('Relay offline mocks passed: unauthorized, digits, quota without retry, discovery, translation, header-only key')
