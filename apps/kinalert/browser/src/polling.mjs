export class PollGate {
 constructor(){this.reset();}
 reset(){this.nextAt=0;this.failures=0;}
 begin(now,online,force=false){if(!online||(!force&&now<this.nextAt))return false;this.nextAt=now+1000;return true;}
 success(now,interval){this.failures=0;this.nextAt=now+interval;}
 failure(now){this.failures=Math.min(5,this.failures+1);this.nextAt=now+Math.min(60000,5000*2**(this.failures-1));}
}
