import test from 'node:test';import assert from 'node:assert/strict';
import {PollGate} from '../src/polling.mjs';
test('outage backs off instead of retrying every100ms; offline never polls',()=>{
 const gate=new PollGate();assert.equal(gate.begin(1000,true),true);gate.failure(1000);for(let t=1100;t<6000;t+=100)assert.equal(gate.begin(t,true),false);assert.equal(gate.begin(6000,false),false);assert.equal(gate.begin(6000,true),true);gate.failure(6000);assert.equal(gate.begin(15999,true),false);assert.equal(gate.begin(16000,true),true);gate.success(16000,30000);assert.equal(gate.begin(45999,true),false);assert.equal(gate.begin(46000,true),true);
});
