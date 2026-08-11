/*
Node script to preview and optionally delete objects from a Supabase Storage bucket.
Usage:
  1) npm install @supabase/supabase-js
  2) SUPABASE_URL=https://xyz.supabase.co SERVICE_ROLE_KEY=... BUCKET=my-bucket PREFIX=demo/ node clean_supabase_storage.js

The script lists objects under PREFIX and prompts for confirmation before deleting.
Requires a service_role key (rotate after use).
*/

const { createClient } = require('@supabase/supabase-js');
const readline = require('readline');

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SERVICE_ROLE_KEY;
const BUCKET = process.env.BUCKET;
const PREFIX = process.env.PREFIX || '';
const LIMIT = parseInt(process.env.LIMIT || '1000', 10);

if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !BUCKET) {
  console.error('Missing env: SUPABASE_URL, SERVICE_ROLE_KEY, and BUCKET are required.');
  process.exit(1);
}

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

async function listAll(prefix) {
  let all = [];
  let page = 0;
  let from = 0;
  const per = 1000;
  while (true) {
    const { data, error } = await supabase.storage.from(BUCKET).list(prefix, { limit: per, offset: from });
    if (error) throw error;
    if (!data || data.length === 0) break;
    all = all.concat(data.map(d => d.name));
    if (data.length < per) break;
    from += per;
    page++;
    if (page > 100) break;
  }
  return all;
}

async function confirm(question) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  return new Promise(resolve => rl.question(question, ans => { rl.close(); resolve(ans.trim().toLowerCase()); }));
}

(async () => {
  try {
    console.log(`Listing objects in bucket=${BUCKET} prefix='${PREFIX}' ...`);
    const objects = await listAll(PREFIX);
    if (!objects.length) { console.log('No objects found.'); return; }
    console.log(`Found ${objects.length} objects. Sample (first 50):`);
    objects.slice(0,50).forEach((o,i) => console.log(`${i+1}. ${o}`));

    const ans = await confirm('\nProceed to delete these objects? Type YES to confirm: ');
    if (ans !== 'yes') { console.log('Aborting. No changes made.'); return; }

    // Delete in batches
    const chunkSize = 100;
    for (let i=0;i<objects.length;i+=chunkSize) {
      const chunk = objects.slice(i, i+chunkSize);
      const { data, error } = await supabase.storage.from(BUCKET).remove(chunk);
      if (error) {
        console.error('Error deleting chunk:', error.message || error);
        process.exit(2);
      }
      console.log(`Deleted ${Math.min(i+chunk.length, objects.length)}/${objects.length}`);
    }

    console.log('Deletion complete. Rotate the service_role key in Supabase Dashboard now.');
  } catch (e) {
    console.error('Failed:', e.message || e);
    process.exit(1);
  }
})();
