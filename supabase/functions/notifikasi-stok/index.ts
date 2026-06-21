// supabase/functions/notifikasi-stok/index.ts
import { serve } from "https://deno.land/std/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js";

serve(async (req) => {
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );

  // Cari produk dengan stok ≤ 5
  const { data: stokMenipis } = await supabase
    .from("produk")
    .select("id, nama_produk, stok, pemilik_id, pemilik_usaha(user_id, users(fcm_token))")
    .lte("stok", 5)
    .eq("status", "aktif");

  for (const produk of stokMenipis ?? []) {
    const fcmToken = produk.pemilik_usaha?.users?.fcm_token;
    if (!fcmToken) continue;

    // Kirim FCM push notification
    await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Authorization": `key=${Deno.env.get("FCM_SERVER_KEY")}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        to: fcmToken,
        notification: {
          title: "⚠ Stok Menipis!",
          body: `${produk.nama_produk} tersisa ${produk.stok} unit. Segera restok!`,
        },
      }),
    });
  }

  return new Response(JSON.stringify({ sent: stokMenipis?.length }));
});

// Deploy: supabase functions deploy notifikasi-stok
// Schedule via pg_cron setiap hari pukul 08.00 WIB