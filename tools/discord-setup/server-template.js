'use strict';
// Describes the whole UniqCore Discord server. Edit this file, then run setup.js again:
// the script is idempotent and only creates what is missing.

const GITHUB = 'https://github.com/uniqcore/uniqcore';

// Permission names are discord.js PermissionFlagsBits keys.
const roles = [
  { name: 'Owner', color: 0xe74c3c, hoist: true, permissions: ['Administrator'] },
  { name: 'Admin', color: 0xe67e22, hoist: true, permissions: ['Administrator'] },
  {
    name: 'Moderator', color: 0x2ecc71, hoist: true,
    permissions: ['KickMembers', 'BanMembers', 'ManageMessages', 'ManageThreads', 'ModerateMembers', 'MuteMembers', 'ViewAuditLog', 'MentionEveryone'],
  },
  { name: 'Developer', color: 0x3498db, hoist: true, permissions: [] },
  { name: 'Contributor', color: 0x1abc9c, hoist: true, permissions: [] },
  { name: 'Server Owner', color: 0x9b59b6, hoist: false, permissions: [] },
  { name: 'Bots', color: 0x95a5a6, hoist: false, permissions: [] },
  { name: 'Muted', color: 0x546e7a, hoist: false, permissions: [] },
];

// Channel access presets (see buildOverwrites in setup.js):
//   public   everyone can read and write
//   readonly everyone can read, only staff can write
//   feed     like readonly; GitHub webhooks post here
//   dev      only Developer / Contributor / staff
//   staff    only Owner / Admin / Moderator
const categories = [
  {
    name: 'INFORMATION',
    channels: [
      { name: 'welcome', type: 'text', access: 'readonly', topic: 'Start here: what UniqCore is and where to find things.', seed: 'welcome' },
      { name: 'rules', type: 'text', access: 'readonly', topic: 'Server rules. Read them before posting.', seed: 'rules' },
      { name: 'announcements', type: 'announcement', access: 'readonly', topic: 'Official UniqCore announcements.' },
      { name: 'faq', type: 'text', access: 'readonly', topic: 'Frequently asked questions.', seed: 'faq' },
    ],
  },
  {
    name: 'UNIQCORE',
    channels: [
      { name: 'releases', type: 'text', access: 'feed', topic: 'New UniqCore releases, straight from GitHub.', webhook: 'releases' },
      { name: 'github-feed', type: 'text', access: 'feed', topic: 'Commits, pull requests and issues from github.com/uniqcore/uniqcore.', webhook: 'github' },
    ],
  },
  {
    name: 'COMMUNITY',
    channels: [
      { name: 'general', type: 'text', access: 'public', topic: 'General chat about FiveM and UniqCore.' },
      { name: 'introductions', type: 'text', access: 'public', topic: 'Say hi and tell us about your server.' },
      { name: 'showcase', type: 'text', access: 'public', topic: 'Show off your server, scripts and screenshots.' },
      { name: 'off-topic', type: 'text', access: 'public', topic: 'Everything else.' },
    ],
  },
  {
    name: 'SUPPORT',
    channels: [
      { name: 'installation-help', type: 'text', access: 'public', topic: 'Installing UniqCore: txAdmin recipe, database, server.cfg.' },
      { name: 'framework-support', type: 'text', access: 'public', topic: 'Questions about uq-core and the built-in resources.' },
      { name: 'script-support', type: 'text', access: 'public', topic: 'Running QBCore, Qbox and ESX scripts on UniqCore.' },
      {
        name: 'bug-reports', type: 'forum', access: 'public',
        topic: 'One post per bug. Include your UniqCore version, the resource name, the F8 / server console error and steps to reproduce. Confirmed bugs are tracked on GitHub.',
        tags: ['Core', 'Resource', 'Bridge', 'SQL', 'Confirmed', 'Fixed', "Won't fix"],
      },
      {
        name: 'suggestions', type: 'forum', access: 'public',
        topic: 'One post per idea. Explain the problem it solves, not just the feature.',
        tags: ['Core', 'Resource', 'Docs', 'Planned', 'Done', 'Declined'],
      },
    ],
  },
  {
    name: 'DEVELOPMENT',
    channels: [
      { name: 'dev-chat', type: 'text', access: 'dev', topic: 'Framework development discussion (Developers and Contributors).' },
      { name: 'contributing', type: 'text', access: 'readonly', topic: `How to contribute: fork ${GITHUB}, open a pull request.` },
    ],
  },
  {
    name: 'STAFF',
    channels: [
      { name: 'staff-chat', type: 'text', access: 'staff', topic: 'Staff only.' },
      { name: 'mod-log', type: 'text', access: 'staff', topic: 'Moderation log.' },
      { name: 'mod-updates', type: 'text', access: 'staff', topic: 'Discord community updates land here.' },
    ],
  },
  {
    name: 'VOICE',
    channels: [
      { name: 'Lounge', type: 'voice', access: 'public' },
      { name: 'Support Voice', type: 'voice', access: 'public' },
      { name: 'Dev Voice', type: 'voice', access: 'dev' },
    ],
  },
];

// Channels that must exist before Discord's Community mode (needed for forums and
// announcement channels) can be switched on.
const community = { rules: 'rules', updates: 'mod-updates' };

// GitHub -> Discord webhooks, one per webhook name used above.
const githubHooks = {
  releases: ['release'],
  github: ['push', 'pull_request', 'issues'],
};

const seeds = {
  welcome: {
    title: 'Welcome to UniqCore',
    color: 0x3498db,
    description:
      'UniqCore is an open-source FiveM roleplay framework forked from QBCore. It keeps the QBCore resource ' +
      'layout under `uq-` names, ships with bridges for Qbox (`qbx_core`) and ESX (`es_extended`), and installs ' +
      'with a txAdmin recipe.\n\n' +
      '**Heads up:** UniqCore is a young project (v0.1.0 pre-release). Expect rough edges and please report them.',
    fields: [
      { name: 'Get started', value: `Install guide and txAdmin recipe: [docs/INSTALL.md](${GITHUB}/blob/main/docs/INSTALL.md)` },
      { name: 'Get help', value: 'Post in #installation-help, #framework-support or #script-support.' },
      { name: 'Report a bug / suggest a feature', value: 'Use the #bug-reports and #suggestions forums.' },
      { name: 'Follow development', value: `#releases and #github-feed mirror [the repository](${GITHUB}).` },
    ],
  },
  rules: {
    title: 'Server rules',
    color: 0xe74c3c,
    description: [
      '**1. Be respectful.** No harassment, hate speech, discrimination or personal attacks.',
      '**2. English only** in public channels so everyone can help and be helped.',
      '**3. Ask good questions.** Say what you did, what you expected, what happened, and paste the full error text.',
      '**4. No spam or self-promotion.** Advertise your server or scripts only in #showcase.',
      '**5. No leaked or stolen resources.** Do not share, request or sell leaked, cracked or ripped scripts.',
      '**6. No piracy or illegal content**, including NSFW content.',
      '**7. Keep it on topic** and in the right channel.',
      '**8. Listen to the staff.** Moderators may act at their discretion.',
      '',
      "Discord's Terms of Service and Community Guidelines apply.",
    ].join('\n'),
  },
  faq: {
    title: 'Frequently asked questions',
    color: 0x2ecc71,
    fields: [
      { name: 'What is UniqCore?', value: 'A FiveM framework forked from QBCore. Resources are named `uq-*`.' },
      { name: 'Can I run my QBCore scripts?', value: 'Resources carry `qb-*` aliases and the core keeps QBCore-style exports, so many scripts work with little or no change. Test every script before using it on a live server.' },
      { name: 'What about Qbox and ESX scripts?', value: `Bridges for \`qbx_core\` and \`es_extended\` are included. See the [Qbox](${GITHUB}/blob/main/docs/QBOX.md) and [ESX](${GITHUB}/blob/main/docs/ESX.md) docs.` },
      { name: 'How do I install it?', value: `Use the txAdmin recipe or the manual steps in [docs/INSTALL.md](${GITHUB}/blob/main/docs/INSTALL.md). You also need \`oxmysql\`.` },
      { name: 'How do I report a bug?', value: 'Open a post in #bug-reports with your version, the resource, the console error and reproduction steps.' },
    ],
  },
};

module.exports = { roles, categories, community, githubHooks, seeds };
