'use strict';
/**
 * Builds the UniqCore Discord server from server-template.js and wires GitHub webhooks.
 *
 *   node --env-file=.env setup.js            build / repair the server
 *   node setup.js --dry-run                  print the plan, touch nothing
 *
 * Idempotent: roles, categories, channels and webhooks are looked up by name first.
 */
const tpl = require('./server-template');

const DRY = process.argv.includes('--dry-run');

function printPlan() {
  console.log('Roles:');
  for (const r of tpl.roles) console.log(`  @${r.name}`);
  for (const c of tpl.categories) {
    console.log(`\n${c.name}`);
    for (const ch of c.channels) {
      const extra = [ch.access, ch.webhook ? `webhook:${ch.webhook}` : '', ch.seed ? 'seeded' : ''].filter(Boolean).join(', ');
      console.log(`  [${ch.type}] ${ch.name}  (${extra})`);
    }
  }
  console.log('\nGitHub hooks:', JSON.stringify(tpl.githubHooks));
}

if (DRY) {
  printPlan();
  process.exit(0);
}

const {
  Client, GatewayIntentBits, ChannelType, OverwriteType, EmbedBuilder,
} = require('discord.js');

const { DISCORD_TOKEN, GUILD_ID, GITHUB_TOKEN } = process.env;
const GITHUB_REPO = process.env.GITHUB_REPO || 'uniqcore/uniqcore';

if (!DISCORD_TOKEN || !GUILD_ID) {
  console.error('DISCORD_TOKEN and GUILD_ID are required. Copy .env.example to .env and fill it in.');
  process.exit(1);
}

const TYPE = {
  text: ChannelType.GuildText,
  announcement: ChannelType.GuildAnnouncement,
  forum: ChannelType.GuildForum,
  voice: ChannelType.GuildVoice,
};

const report = { created: [], existing: [], warnings: [] };
const made = (what) => { report.created.push(what); console.log(`  + ${what}`); };
const had = (what) => { report.existing.push(what); console.log(`  = ${what}`); };
const warn = (what) => { report.warnings.push(what); console.log(`  ! ${what}`); };

const BLOCK_WRITE = ['SendMessages', 'SendMessagesInThreads', 'CreatePublicThreads', 'CreatePrivateThreads'];
const MUTED_DENY = [...BLOCK_WRITE, 'AddReactions', 'Speak'];

function buildOverwrites(access, R, everyoneId, botId) {
  const staff = [R.Owner, R.Admin, R.Moderator].filter(Boolean);
  const devs = [R.Developer, R.Contributor].filter(Boolean);
  const ow = [];
  switch (access) {
    case 'readonly':
    case 'feed':
      ow.push({ id: everyoneId, deny: BLOCK_WRITE });
      for (const r of staff) ow.push({ id: r.id, allow: ['SendMessages'] });
      break;
    case 'dev':
      ow.push({ id: everyoneId, deny: ['ViewChannel'] });
      for (const r of [...staff, ...devs]) ow.push({ id: r.id, allow: ['ViewChannel', 'SendMessages', 'Connect', 'Speak'] });
      break;
    case 'staff':
      ow.push({ id: everyoneId, deny: ['ViewChannel'] });
      for (const r of staff) ow.push({ id: r.id, allow: ['ViewChannel', 'SendMessages', 'Connect', 'Speak'] });
      break;
    default: // public
      break;
  }
  if (access !== 'staff' && access !== 'dev' && R.Muted) ow.push({ id: R.Muted.id, deny: MUTED_DENY });
  if (access !== 'public') {
    ow.push({
      id: botId, type: OverwriteType.Member, allow: ['ViewChannel', 'SendMessages', 'EmbedLinks', 'ManageWebhooks'],
    });
  }
  return ow;
}

async function ensureRoles(guild) {
  const R = {};
  console.log('\nRoles');
  for (const def of tpl.roles) {
    let role = guild.roles.cache.find((r) => r.name === def.name);
    if (role) {
      had(`role @${def.name}`);
    } else {
      role = await guild.roles.create({
        name: def.name, color: def.color, hoist: def.hoist, permissions: def.permissions, reason: 'UniqCore setup',
      });
      made(`role @${def.name}`);
    }
    R[def.name] = role;
  }
  return R;
}

async function ensureCategory(guild, name) {
  const found = guild.channels.cache.find((c) => c.type === ChannelType.GuildCategory && c.name === name);
  if (found) return found;
  const cat = await guild.channels.create({ name, type: ChannelType.GuildCategory, reason: 'UniqCore setup' });
  made(`category ${name}`);
  return cat;
}

function findChannel(guild, parent, def) {
  const families = def.type === 'voice'
    ? [ChannelType.GuildVoice]
    : [ChannelType.GuildText, ChannelType.GuildAnnouncement, ChannelType.GuildForum];
  return guild.channels.cache.find((c) => c.parentId === parent.id && c.name === def.name && families.includes(c.type));
}

async function createChannel(guild, parent, def, ctx) {
  let type = TYPE[def.type];
  const needsCommunity = def.type === 'forum' || def.type === 'announcement';
  if (needsCommunity && !ctx.community) {
    warn(`${def.name}: Community mode is off, creating a normal text channel instead`);
    type = ChannelType.GuildText;
  }
  const base = {
    name: def.name,
    type,
    parent: parent.id,
    permissionOverwrites: buildOverwrites(def.access, ctx.R, guild.roles.everyone.id, ctx.botId),
    reason: 'UniqCore setup',
  };
  if (def.topic && type !== ChannelType.GuildVoice) base.topic = def.topic;
  if (type === ChannelType.GuildForum && def.tags) base.availableTags = def.tags.map((name) => ({ name }));
  try {
    return await guild.channels.create(base);
  } catch (err) {
    if (needsCommunity && type !== ChannelType.GuildText) {
      warn(`${def.name}: could not create as ${def.type} (${err.message}), using a text channel`);
      return guild.channels.create({ ...base, type: ChannelType.GuildText, availableTags: undefined });
    }
    throw err;
  }
}

async function ensureChannel(guild, parent, def, ctx) {
  const found = findChannel(guild, parent, def);
  if (found) {
    had(`#${def.name}`);
    if ((def.type === 'forum' || def.type === 'announcement') && found.type === ChannelType.GuildText && ctx.community) {
      warn(`#${def.name} exists as a text channel. Delete it and run this script again to recreate it as a ${def.type} channel.`);
    }
    return found;
  }
  const ch = await createChannel(guild, parent, def, ctx);
  made(`#${def.name}`);
  return ch;
}

async function tryEnableCommunity(guild, ctx) {
  if (guild.features.includes('COMMUNITY')) return true;
  const rules = guild.channels.cache.find((c) => c.name === tpl.community.rules);
  const updates = guild.channels.cache.find((c) => c.name === tpl.community.updates);
  if (!rules || !updates) return false;
  try {
    await guild.edit({
      features: [...guild.features, 'COMMUNITY'],
      rulesChannel: rules.id,
      publicUpdatesChannel: updates.id,
      verificationLevel: 1,
      explicitContentFilter: 2,
      preferredLocale: 'en-US',
      reason: 'UniqCore setup: enable Community',
    });
    made('Community mode enabled');
    return true;
  } catch (err) {
    warn(`Could not enable Community mode automatically (${err.message}). Enable it in Server Settings, delete #announcements, #bug-reports and #suggestions, then run this script again to recreate them as announcement / forum channels.`);
    return false;
  }
}

async function seedMessage(channel, seedName) {
  const seed = tpl.seeds[seedName];
  if (!seed) return;
  const msgs = await channel.messages.fetch({ limit: 1 });
  if (msgs.size > 0) return;
  const embed = new EmbedBuilder().setTitle(seed.title).setColor(seed.color);
  if (seed.description) embed.setDescription(seed.description);
  if (seed.fields) embed.addFields(seed.fields);
  await channel.send({ embeds: [embed] });
  made(`message in #${channel.name}`);
}

async function ensureWebhook(channel, key) {
  const name = `UniqCore ${key}`;
  const hooks = await channel.fetchWebhooks();
  let hook = hooks.find((h) => h.name === name && h.url);
  if (hook) had(`webhook ${name}`);
  else {
    hook = await channel.createWebhook({ name, reason: 'UniqCore setup: GitHub feed' });
    made(`webhook ${name}`);
  }
  return hook;
}

async function ensureGithubHook(url, events) {
  const api = `https://api.github.com/repos/${GITHUB_REPO}/hooks`;
  const headers = {
    Authorization: `Bearer ${GITHUB_TOKEN}`,
    Accept: 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'Content-Type': 'application/json',
  };
  const listRes = await fetch(api, { headers });
  if (!listRes.ok) throw new Error(`GitHub ${listRes.status}: ${(await listRes.text()).slice(0, 160)}`);
  const hit = (await listRes.json()).find((h) => h.config && h.config.url === url);
  const body = JSON.stringify({
    name: 'web', active: true, events, config: { url, content_type: 'json', insecure_ssl: '0' },
  });
  const res = await fetch(hit ? `${api}/${hit.id}` : api, { method: hit ? 'PATCH' : 'POST', headers, body });
  if (!res.ok) throw new Error(`GitHub ${res.status}: ${(await res.text()).slice(0, 160)}`);
  return hit ? 'updated' : 'created';
}

async function run(client) {
  const guild = await client.guilds.fetch(GUILD_ID);
  await guild.channels.fetch();
  await guild.roles.fetch();
  console.log(`Server: ${guild.name}`);

  const ctx = { R: await ensureRoles(guild), botId: client.user.id, community: guild.features.includes('COMMUNITY') };

  // Bootstrap: the two channels Community mode needs, then try to enable it.
  console.log('\nChannels');
  const wanted = (n) => tpl.categories.flatMap((c) => c.channels.map((ch) => ({ c, ch }))).find((x) => x.ch.name === n);
  for (const n of [tpl.community.rules, tpl.community.updates]) {
    const { c, ch } = wanted(n);
    const parent = await ensureCategory(guild, c.name);
    await ensureChannel(guild, parent, ch, ctx);
  }
  ctx.community = await tryEnableCommunity(guild, ctx);

  const webhooks = {};
  for (const cat of tpl.categories) {
    const parent = await ensureCategory(guild, cat.name);
    for (const def of cat.channels) {
      const channel = await ensureChannel(guild, parent, def, ctx);
      if (def.seed && channel.isTextBased()) await seedMessage(channel, def.seed);
      if (def.webhook && channel.isTextBased()) webhooks[def.webhook] = await ensureWebhook(channel, def.webhook);
    }
    // Keep the order from the template even though some channels were created early.
    try {
      let pos = 0;
      for (const def of cat.channels) {
        const ch = findChannel(guild, parent, def);
        if (ch && ch.position !== pos) await ch.setPosition(pos);
        pos += 1;
      }
    } catch (err) {
      warn(`Could not reorder channels in ${cat.name}: ${err.message}`);
    }
  }
  try {
    const order = tpl.categories.map((c) => c.name);
    for (let i = 0; i < order.length; i += 1) {
      const cat = guild.channels.cache.find((c) => c.type === ChannelType.GuildCategory && c.name === order[i]);
      if (cat && cat.position !== i) await cat.setPosition(i);
    }
  } catch (err) {
    warn(`Could not reorder categories: ${err.message}`);
  }

  console.log('\nGitHub');
  for (const [key, events] of Object.entries(tpl.githubHooks)) {
    const hook = webhooks[key];
    if (!hook) continue;
    const url = `${hook.url}/github`;
    if (GITHUB_TOKEN) {
      try {
        const result = await ensureGithubHook(url, events);
        made(`GitHub webhook for ${key} ${result} on ${GITHUB_REPO} (${events.join(', ')})`);
      } catch (err) {
        warn(`GitHub webhook for ${key} failed (${err.message}). Add it manually, see below.`);
        console.log(`    Payload URL: ${url}\n    Content type: application/json\n    Events: ${events.join(', ')}`);
      }
    } else {
      console.log(`  Add this webhook at https://github.com/${GITHUB_REPO}/settings/hooks/new`);
      console.log(`    Payload URL: ${url}\n    Content type: application/json\n    Events: ${events.join(', ')}`);
    }
  }

  console.log(`\nDone: ${report.created.length} created, ${report.existing.length} already existed, ${report.warnings.length} warnings.`);
  console.log('Webhook URLs are secrets. Do not post them anywhere public.');
}

const client = new Client({ intents: [GatewayIntentBits.Guilds] });
client.once('clientReady', async () => {
  try {
    await run(client);
  } catch (err) {
    console.error('\nSetup failed:', err);
    process.exitCode = 1;
  } finally {
    await client.destroy();
  }
});
client.login(DISCORD_TOKEN).catch((err) => {
  console.error('Login failed:', err.message);
  process.exit(1);
});
