export function noDeviceDeliveries(detail){return Object.keys(detail.deliveries??{}).length===0;}
export async function cleanupSyntheticAccounts(manifest,identity,save){
 for(const user of manifest.accounts){
  if(user.deleted)continue;
  if(!user.email.startsWith('kinalert-ai-test-')||!user.email.endsWith('@example.invalid'))throw Error('unexpected_fixture_account');
  try{const login=await identity('refresh',{refreshToken:user.refreshToken});await identity('delete',{idToken:login.idToken});}
  catch(e){if(!['USER_NOT_FOUND','EMAIL_NOT_FOUND'].includes(e.code))throw e;}
  user.deleted=true;await save();
 }
}
