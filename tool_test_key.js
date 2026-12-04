// Test only: builds a throwaway key with the same code as the key page.
const forge=require('node-forge');
async function keyPair(){
  try{
    const k=await crypto.subtle.generateKey({name:'RSASSA-PKCS1-v1_5',modulusLength:2048,publicExponent:new Uint8Array([1,0,1]),hash:'SHA-256'},true,['sign','verify']);
    const der=async(f,key)=>forge.asn1.fromDer(forge.util.createBuffer(await crypto.subtle.exportKey(f,key)));
    return {privateKey:forge.pki.privateKeyFromAsn1(await der('pkcs8',k.privateKey)),publicKey:forge.pki.publicKeyFromAsn1(await der('spki',k.publicKey))};
  }catch(e){return forge.pki.rsa.generateKeyPair({bits:2048,e:0x10001});}
}
async function makeKeystore(password){
  const k=await keyPair(), c=forge.pki.createCertificate();
  c.publicKey=k.publicKey;
  c.serialNumber='01'+forge.util.bytesToHex(forge.random.getBytesSync(8));
  c.validity.notBefore=new Date(Date.now()-864e5);
  c.validity.notAfter=new Date();c.validity.notAfter.setFullYear(c.validity.notAfter.getFullYear()+40);
  const who=[{name:'commonName',value:'ons'}];c.setSubject(who);c.setIssuer(who);
  c.sign(k.privateKey,forge.md.sha256.create());
  const p12=forge.pkcs12.toPkcs12Asn1(k.privateKey,[c],password,{algorithm:'3des',friendlyName:'ons',generateLocalKeyId:true});
  const bytes=forge.asn1.toDer(p12).getBytes();
  forge.pkcs12.pkcs12FromAsn1(forge.asn1.fromDer(bytes),password); // يفتح بكلمة المرور نفسها
  const md=forge.md.sha256.create();md.update(forge.asn1.toDer(forge.pki.certificateToAsn1(c)).getBytes());
  return {base64:forge.util.encode64(bytes),fingerprint:md.digest().toHex()};
}
makeKeystore(process.env.PW).then(r=>{console.error('expected certificate SHA-256: '+r.fingerprint);process.stdout.write(r.base64)});
