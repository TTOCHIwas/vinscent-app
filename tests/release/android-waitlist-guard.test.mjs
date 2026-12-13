import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createWaitlistGuard } from '../../scripts/x240/android-waitlist-guard.mjs';

function call(guard, client='192.0.2.1', now=0, method='POST', size='85', origin='https://danjjan-policy.pages.dev', path='/android-waitlist') {
  return guard(new Request('https://example.invalid'+path, {method, headers:{
    'CF-Connecting-IP':client, origin, 'Content-Length':size, 'Content-Type':'application/json'
  }}), now);
}
test('only the exact waitlist endpoint is handled before normal auth',()=>{
  const guard=createWaitlistGuard();
  for (const p of ['/delete-account','/android-waitlist/other','/android-waitlist/']) {
    assert.equal(call(guard,undefined,0,'POST','100',undefined,p),null);
  }
  assert.equal(call(guard,undefined,0,'GET').status,405);
  assert.equal(call(guard,undefined,0,'POST','85','https://other.invalid').status,403);
  assert.equal(call(guard,undefined,0,'POST','1025').status,413);
  assert.equal(call(guard,undefined,0,'OPTIONS').status,204);
});
test('admission limit is applied before launching the function worker and expires',()=>{
  const guard=createWaitlistGuard();
  for(let i=0;i<5;i++) assert.equal(call(guard,undefined,i*1000),true);
  assert.equal(call(guard,undefined,5100).status,429);
  assert.equal(call(guard,'192.0.2.2',5200),true);
  assert.equal(call(guard,undefined,60001),true);
});
test('one process also caps aggregate work when clients change',()=>{
  const guard=createWaitlistGuard();
  for(let i=0;i<60;i++) assert.equal(call(guard,'192.0.2.'+i,250*i),true);
  assert.equal(call(guard,'192.0.2.99',16000).status,429);
  const burst=createWaitlistGuard();
  for(let i=0;i<4;i++) assert.equal(call(burst,'192.0.2.'+i),true);
  assert.equal(call(burst,'192.0.2.100').status,429);
});
