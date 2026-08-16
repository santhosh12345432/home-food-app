// Razorpay gateway for the Home Food Marketplace.
//
// Deploy:
//   supabase functions deploy razorpay --no-verify-jwt
//   supabase secrets set RAZORPAY_KEY_ID=... RAZORPAY_KEY_SECRET=... \
//     RAZORPAY_WEBHOOK_SECRET=... SUPABASE_SERVICE_ROLE_KEY=...
//
// Actions (POST, body must include an "action" field):
//   - create-order  { action, order_id }  -> creates a Razorpay order for the
//     caller's own pending order and returns checkout params.
//   - verify-payment { action, razorpay_order_id, razorpay_payment_id,
//     razorpay_signature } -> HMAC-verifies the client signature, confirms the
//     payment was captured with Razorpay, then marks it SUCCESS.
//   - create-refund { action, order_id } -> initiates a Razorpay refund for a
//     cancelled, paid order (caller's own order, awaiting refund).
//   - webhook       Raw Razorpay event (X-Razorpay-Signature verified).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const RAZORPAY_KEY_ID = Deno.env.get("RAZORPAY_KEY_ID") ?? "";
const RAZORPAY_KEY_SECRET = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";
const RAZORPAY_WEBHOOK_SECRET = Deno.env.get("RAZORPAY_WEBHOOK_SECRET") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const RAZORPAY_API = "https://api.razorpay.com/v1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function basicAuth(): string {
  return "Basic " + btoa(`${RAZORPAY_KEY_ID}:${RAZORPAY_KEY_SECRET}`);
}

async function razorpayRequest(
  path: string,
  body?: Record<string, unknown>,
): Promise<Record<string, unknown>> {
  const res = await fetch(`${RAZORPAY_API}${path}`, {
    method: body ? "POST" : "GET",
    headers: {
      Authorization: basicAuth(),
      "Content-Type": "application/json",
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`Razorpay error ${res.status}: ${text}`);
  }
  return await res.json();
}

async function hmacSha256(secret: string, data: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(data),
  );
  return [...new Uint8Array(signature)]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function getServiceClient() {
  return createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}

async function getUserFromRequest(req: Request) {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) throw new Error("Missing authorization header");
  const client = createClient(SUPABASE_URL, SUPABASE_ANON_KEY_PLACEHOLDER(), {
    global: { headers: { Authorization: authHeader } },
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data, error } = await client.auth.getUser();
  if (error || !data.user) throw new Error("Invalid session");
  return data.user;
}

// Placeholder so this file is valid before secrets exist; replaced by the
// anon key configured in the project (see CONFIGURATION.md).
function SUPABASE_ANON_KEY_PLACEHOLDER(): string {
  return Deno.env.get("SUPABASE_ANON_KEY") ?? "";
}

async function handleCreateOrder(req: Request, body: Record<string, unknown>) {
  const user = await getUserFromRequest(req);
  const orderId = String(body["order_id"] ?? "");

  const service = getServiceClient();
  const { data: order, error: orderError } = await service
    .from("orders")
    .select("id, order_number, customer_id, total")
    .eq("id", orderId)
    .single();
  if (orderError || !order) return json({ error: "Order not found" }, 404);
  if (order.customer_id !== user.id) return json({ error: "Permission denied" }, 403);

  const { data: payment, error: paymentError } = await service
    .from("payments")
    .select("id, order_id, amount, status, razorpay_order_id")
    .eq("order_id", orderId)
    .single();
  if (paymentError || !payment) return json({ error: "Payment not found" }, 404);
  if (payment.status !== "PENDING" && payment.status !== "FAILED") {
    return json({ error: "Payment already processed" }, 409);
  }

  // A still-pending attempt reuses the existing Razorpay order.
  if (payment.status === "PENDING" && payment.razorpay_order_id) {
    return json({
      key: RAZORPAY_KEY_ID,
      order_id: payment.razorpay_order_id,
      amount: Math.round(Number(payment.amount) * 100),
      currency: "INR",
    });
  }

  // Fresh attempt after a previous failure: create a new Razorpay order.
  const razorpayOrder = await razorpayRequest("/orders", {
    amount: Math.round(Number(payment.amount) * 100),
    currency: "INR",
    receipt: String(order.order_number),
    notes: { order_id: order.id },
  });

  await service
    .from("payments")
    .update({
      razorpay_order_id: String(razorpayOrder["id"]),
      razorpay_payment_id: null,
      razorpay_signature: null,
      status: "PENDING",
      metadata: null,
    })
    .eq("id", payment.id);

  return json({
    key: RAZORPAY_KEY_ID,
    order_id: String(razorpayOrder["id"]),
    amount: razorpayOrder["amount"],
    currency: razorpayOrder["currency"] ?? "INR",
  });
}

async function handleVerifyPayment(_req: Request, body: Record<string, unknown>) {
  const razorpayOrderId = String(body["razorpay_order_id"] ?? "");
  const razorpayPaymentId = String(body["razorpay_payment_id"] ?? "");
  const razorpaySignature = String(body["razorpay_signature"] ?? "");

  if (!razorpayOrderId || !razorpayPaymentId || !razorpaySignature) {
    return json({ error: "Missing payment params" }, 400);
  }

  const expected = await hmacSha256(
    RAZORPAY_KEY_SECRET,
    `${razorpayOrderId}|${razorpayPaymentId}`,
  );
  if (expected !== razorpaySignature) {
    return json({ error: "Signature mismatch" }, 400);
  }

  // Confirm with Razorpay that the payment was actually captured.
  const rzPayment = await razorpayRequest(`/payments/${razorpayPaymentId}`);
  if (String(rzPayment["status"]) !== "captured") {
    return json({ error: "Payment not captured" }, 400);
  }

  const service = getServiceClient();
  await service
    .from("payments")
    .update({
      razorpay_payment_id: razorpayPaymentId,
      razorpay_signature: razorpaySignature,
      status: "SUCCESS",
      method: methodFromRazorpay(String(rzPayment["method"] ?? "OTHER")),
      metadata: { razorpay: rzPayment },
    })
    .eq("razorpay_order_id", razorpayOrderId);

  await service
    .from("orders")
    .update({ payment_status: "SUCCESS" })
    .eq("id", (await service
      .from("payments")
      .select("order_id")
      .eq("razorpay_order_id", razorpayOrderId)
      .maybeSingle()).data?.order_id ?? "");

  return json({ ok: true });
}

async function handleCreateRefund(req: Request, body: Record<string, unknown>) {
  const user = await getUserFromRequest(req);
  const orderId = String(body["order_id"] ?? "");

  const service = getServiceClient();
  const { data: order, error: orderError } = await service
    .from("orders")
    .select("id, customer_id, payment_status")
    .eq("id", orderId)
    .single();
  if (orderError || !order) return json({ error: "Order not found" }, 404);
  if (order.customer_id !== user.id) return json({ error: "Permission denied" }, 403);
  if (order.payment_status !== "REFUND_PENDING") {
    return json({ error: "Order is not awaiting a refund" }, 400);
  }

  const { data: payment, error: paymentError } = await service
    .from("payments")
    .select("id, status, razorpay_payment_id")
    .eq("order_id", orderId)
    .single();
  if (paymentError || !payment) return json({ error: "Payment not found" }, 404);
  if (payment.status !== "SUCCESS" || !payment.razorpay_payment_id) {
    return json({ error: "No charge to refund" }, 400);
  }

  const { data: refund, error: refundError } = await service
    .from("refunds")
    .select("id, amount, status, provider_refund_id")
    .eq("order_id", orderId)
    .maybeSingle();
  if (refundError || !refund) return json({ error: "Refund not found" }, 404);
  if (refund.status !== "PENDING" || refund.provider_refund_id) {
    return json({ error: "Refund already processed" }, 409);
  }

  const rzRefund = await razorpayRequest(
    `/payments/${payment.razorpay_payment_id}/refunds`,
    { amount: Math.round(Number(refund.amount) * 100) },
  );

  await service
    .from("refunds")
    .update({ provider_refund_id: String(rzRefund["id"]) })
    .eq("id", refund.id);

  return json({ ok: true });
}

function methodFromRazorpay(method: string): string {
  switch (method.toLowerCase()) {
    case "upi": return "UPI";
    case "card": return "CARD";
    case "netbanking": return "NETBANKING";
    case "wallet": return "WALLET";
    default: return "OTHER";
  }
}

async function handleWebhook(req: Request) {
  const raw = await req.text();
  const signature = req.headers.get("X-Razorpay-Signature") ?? "";
  const expected = await hmacSha256(RAZORPAY_WEBHOOK_SECRET, raw);
  if (expected !== signature) return json({ error: "Invalid webhook signature" }, 400);

  const event = JSON.parse(raw);
  const entity = event.payload?.payment?.entity;
  const service = getServiceClient();

  switch (event.event) {
    case "payment.captured":
      await service
        .from("payments")
        .update({
          razorpay_payment_id: entity?.id,
          status: "SUCCESS",
          method: entity?.method ? methodFromRazorpay(entity.method) : undefined,
          metadata: { webhook: entity },
        })
        .eq("razorpay_order_id", entity?.order_id);
      await service
        .from("orders")
        .update({ payment_status: "SUCCESS" })
        .eq("id", entity?.notes?.order_id ?? "");
      break;

    case "payment.failed":
      await service
        .from("payments")
        .update({ status: "FAILED", metadata: { webhook: entity } })
        .eq("razorpay_order_id", entity?.order_id);
      await service
        .from("orders")
        .update({ payment_status: "FAILED" })
        .eq("id", entity?.notes?.order_id ?? "");
      break;

    case "refund.processed":
      await service
        .from("refunds")
        .update({ status: "PROCESSED", provider_refund_id: entity?.id, processed_at: new Date().toISOString() })
        .eq("provider_refund_id", entity?.id);
      break;

    default:
      break;
  }

  return json({ ok: true });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const url = new URL(req.url);
    const isWebhook = url.pathname.endsWith("/webhook") || url.searchParams.get("action") === "webhook";
    if (isWebhook) return await handleWebhook(req);

    const body = await req.json().catch(() => ({}));
    switch (body["action"]) {
      case "create-order":
        return await handleCreateOrder(req, body);
      case "verify-payment":
        return await handleVerifyPayment(req, body);
      case "create-refund":
        return await handleCreateRefund(req, body);
      default:
        return json({ error: "Unknown action" }, 400);
    }
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Unexpected error" }, 500);
  }
});
