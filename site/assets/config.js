// Site-wide settings: fill these in before going live.
window.PW_CONFIG = {
  // CurseForge project page of the addon (once published)
  curseforgeUrl: "https://www.curseforge.com/wow/addons/perilwatch",
  // RestedXP affiliate link (from the RestedXP affiliate dashboard)
  restedxpAffiliateUrl: "https://shop.restedxp.com/ref/wanteder/",
  // Official RestedXP affiliate banners (creative ID + image hosted by RestedXP), one picked at random.
  restedxpBanners: [
    { id: 8, img: "https://shop.restedxp.com/wp-content/uploads/2025/02/rxp-affiliate-1.png" },
    { id: 9, img: "https://shop.restedxp.com/wp-content/uploads/2025/02/rxp-affiliate-2.png" },
    { id: 29, img: "https://shop.restedxp.com/wp-content/uploads/2025/05/rxp-affiliate-7.png" },
  ],
  // Ko-fi or Patreon page (voluntary support, never unlocks features)
  supportUrl: "https://ko-fi.com/foreverworkshop",
  // Discord invite
  discordUrl: "https://discord.gg/GB6FY7TFdR",
  // Supabase backend for shared logs and live stats (see backend/001_perilwatch.sql).
  // The publishable/anon key is meant to be public. Empty = sharing disabled,
  // stats fall back to data/deaths.json.
  supabaseUrl: "https://anfdhkfamxqdljcyfkxc.supabase.co",
  supabaseKey: "sb_publishable_7tJs20tW4MbMnzEFKBzy-A_pMHLaRum",
};
