'use strict';
const fs=require('node:fs'), path=require('node:path'), {spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
for (const file of ['index.js', ...['src','test','scripts'].flatMap(dir=>fs.readdirSync(path.join(root,dir)).filter(name=>name.endsWith('.js')).map(name=>`${dir}/${name}`))]) {
  const result=spawnSync(process.execPath,['--check',path.join(root,file)],{stdio:'inherit'});
  if (result.status!==0) process.exit(result.status || 1);
}
