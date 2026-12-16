# Populate the static frontend tier.
# Run from the 3-Tier-Project root folder.
$ErrorActionPreference = "Stop"

if (-not (Test-Path ".\frontend\pages") -or -not (Test-Path ".\frontend\js") -or -not (Test-Path ".\frontend\css")) {
    throw "Expected frontend\pages, frontend\js and frontend\css folders. Run from 3-Tier-Project root."
}

$files = @{}

$files["frontend\index.html"] = @'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Vehicle Assistance</title><link rel="stylesheet" href="/css/style.css">
</head>
<body data-page="home">
<header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/">Home</a><a href="/pages/user/login.html">User Login</a><a href="/pages/user/register.html">Register</a><a href="/pages/staff/login.html">Mechanic</a><a href="/pages/admin/login.html">Admin</a></nav></header>
<main>
<section class="hero"><div><p class="eyebrow">ON-ROAD BREAKDOWN SUPPORT</p><h1>Help when your vehicle needs it most.</h1><p>Request assistance, connect with mechanics and follow your service booking from one place.</p><div class="actions"><a class="button" href="/pages/user/register.html">Get Started</a><a class="button secondary" href="/pages/user/login.html">User Login</a></div></div><div class="hero-card"><div class="hero-icon">＋</div><h2>Need roadside help?</h2><p>Sign in to create a service request and share your location with the assistance team.</p></div></section>
<section class="grid three"><article class="card"><h3>Request assistance</h3><p>Describe your vehicle issue and submit your location.</p></article><article class="card"><h3>Track your booking</h3><p>Follow booking status and assigned mechanic details.</p></article><article class="card"><h3>Verified completion</h3><p>Service completion uses an OTP confirmation process.</p></article></section>
</main><footer>Vehicle Assistance System</footer>
</body></html>
'@

$files["frontend\pages\user\register.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Create account</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-register"><main class="auth-wrap"><section class="auth card"><a href="/" class="brand">Vehicle<span>Assist</span></a><h1>Create user account</h1><p>Register with your email and phone number.</p><form id="register-form"><label>Full name<input name="name" required minlength="2"></label><label>Email<input name="email" type="email" required></label><label>Phone number<input name="phone" inputmode="numeric" maxlength="10" required></label><label>Password<input name="password" type="password" minlength="6" required></label><label>Confirm password<input name="confirm_password" type="password" minlength="6" required></label><button class="button full">Send verification OTP</button></form><p class="message" id="message"></p><p>Already registered? <a href="/pages/user/login.html">Login</a></p></section></main></body></html>
'@

$files["frontend\pages\user\verify-otp.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Verify OTP</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-verify"><main class="auth-wrap"><section class="auth card"><a href="/" class="brand">Vehicle<span>Assist</span></a><h1>Verify your email</h1><p>Enter the six-digit code sent to your email address.</p><form id="verify-form"><label>6-digit OTP<input name="otp" inputmode="numeric" maxlength="6" pattern="[0-9]{6}" required></label><button class="button full">Verify and create account</button></form><button class="button secondary full" id="resend-user-otp" type="button">Resend OTP</button><p class="message" id="message"></p></section></main></body></html>
'@

$files["frontend\pages\user\login.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>User login</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-login"><main class="auth-wrap"><section class="auth card"><a href="/" class="brand">Vehicle<span>Assist</span></a><h1>User login</h1><form id="user-login-form"><label>Email or phone<input name="email_or_phone" required></label><label>Password<input name="password" type="password" required></label><button class="button full">Login</button></form><p class="message" id="message"></p><p>New here? <a href="/pages/user/register.html">Create account</a></p></section></main></body></html>
'@

$files["frontend\pages\user\dashboard.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>User dashboard</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-dashboard"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/user/dashboard.html">Dashboard</a><a href="/pages/user/bookings.html">My bookings</a><button id="user-logout" class="link-button">Logout</button></nav></header><main class="container"><div class="page-heading"><div><p class="eyebrow">USER PORTAL</p><h1>Welcome, <span id="welcome-name">User</span></h1></div><a class="button" href="/pages/user/book.html">Book a mechanic</a></div><section class="card"><h2>Recent bookings</h2><div id="dashboard-bookings" class="data-list">Loading bookings…</div></section><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\pages\user\book.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Book a mechanic</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-book"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/user/dashboard.html">Dashboard</a><a href="/pages/user/bookings.html">My bookings</a></nav></header><main class="container narrow"><section class="card"><h1>Book a mechanic</h1><form id="booking-form"><label>Problem type<select name="problem_type" required><option value="">Select issue</option><option>Engine problem</option><option>Flat tyre</option><option>Battery problem</option><option>Brake problem</option><option>Electrical issue</option><option>Other</option></select></label><label>Describe the issue<textarea name="description" rows="4"></textarea></label><label>Breakdown address<textarea name="address" rows="3" required></textarea></label><label>Alternate phone (optional)<input name="alternate_phone" inputmode="tel" maxlength="15"></label><div class="grid two"><label>Latitude (optional)<input name="latitude" type="number" step="any"></label><label>Longitude (optional)<input name="longitude" type="number" step="any"></label></div><button class="button full">Submit booking</button></form><p class="message" id="message"></p></section></main></body></html>
'@

$files["frontend\pages\user\bookings.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>My bookings</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head>
<body data-page="user-bookings"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/user/dashboard.html">Dashboard</a><a href="/pages/user/book.html">Book mechanic</a><button id="user-logout" class="link-button">Logout</button></nav></header><main class="container"><div class="page-heading"><h1>My bookings</h1><a class="button" href="/pages/user/book.html">New booking</a></div><section id="all-bookings" class="data-list">Loading…</section><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\pages\staff\login.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mechanic login</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="staff-login"><main class="auth-wrap"><section class="auth card"><a href="/" class="brand">Vehicle<span>Assist</span></a><h1>Mechanic login</h1><form id="staff-login-form"><label>Email or phone<input name="email_or_phone" required></label><label>Password<input type="password" name="password" required></label><button class="button full">Login</button></form><p class="message" id="message"></p></section></main></body></html>
'@

$files["frontend\pages\staff\dashboard.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mechanic dashboard</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="staff-dashboard"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/staff/dashboard.html">Dashboard</a><a href="/pages/staff/jobs.html">My jobs</a><button id="staff-logout" class="link-button">Logout</button></nav></header><main class="container"><div class="page-heading"><h1>Mechanic dashboard</h1><a class="button secondary" href="/pages/staff/jobs.html">My jobs</a></div><section class="grid three" id="staff-stats"></section><section class="card"><h2>Available requests</h2><div id="pending-bookings" class="data-list">Loading…</div></section><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\pages\staff\jobs.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>My jobs</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="staff-jobs"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/staff/dashboard.html">Dashboard</a><button id="staff-logout" class="link-button">Logout</button></nav></header><main class="container"><h1>My jobs</h1><div id="staff-jobs" class="data-list">Loading…</div><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\pages\admin\login.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Admin login</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="admin-login"><main class="auth-wrap"><section class="auth card"><a href="/" class="brand">Vehicle<span>Assist</span></a><h1>Administrator login</h1><form id="admin-login-form"><label>Username<input name="username" required></label><label>Password<input name="password" type="password" required></label><button class="button full">Login</button></form><p class="message" id="message"></p></section></main></body></html>
'@

$files["frontend\pages\admin\dashboard.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Admin dashboard</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="admin-dashboard"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/admin/dashboard.html">Dashboard</a><a href="/pages/admin/staff.html">Staff</a><a href="/pages/admin/bookings.html">Bookings</a><button id="admin-logout" class="link-button">Logout</button></nav></header><main class="container"><h1>Administration</h1><section id="admin-stats" class="grid three"></section><div class="actions"><a class="button" href="/pages/admin/staff.html">Manage staff</a><a class="button secondary" href="/pages/admin/bookings.html">View bookings</a></div><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\pages\admin\staff.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Manage staff</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="admin-staff"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/admin/dashboard.html">Dashboard</a><a href="/pages/admin/bookings.html">Bookings</a></nav></header><main class="container"><h1>Staff management</h1><section class="card"><h2>Register mechanic</h2><form id="staff-register-form" class="grid two"><label>Name<input name="name" required></label><label>Phone<input name="phone" required maxlength="10"></label><label>Email<input name="email" type="email" required></label><label>Specialization<input name="specialization" value="General"></label><label>Password<input name="password" type="password" required minlength="6"></label><button class="button">Send OTP</button></form><form id="staff-verify-form" class="grid two"><label>Registration OTP<input name="otp" maxlength="6" required></label><button class="button secondary">Verify and create staff</button></form><p class="message" id="message"></p></section><section class="card"><h2>Registered staff</h2><div id="staff-list" class="data-list">Loading…</div></section></main></body></html>
'@

$files["frontend\pages\admin\bookings.html"] = @'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>All bookings</title><link rel="stylesheet" href="/css/style.css"><script defer src="/js/app.js"></script></head><body data-page="admin-bookings"><header class="topbar"><a class="brand" href="/">Vehicle<span>Assist</span></a><nav><a href="/pages/admin/dashboard.html">Dashboard</a><a href="/pages/admin/staff.html">Staff</a></nav></header><main class="container"><div class="page-heading"><h1>All bookings</h1><div class="actions"><a class="button secondary" href="/api/admin/export/bookings.csv">Export CSV</a><a class="button secondary" href="/api/admin/export/service-history.csv">Service history CSV</a></div></div><div id="admin-bookings" class="data-list">Loading…</div><p class="message" id="message"></p></main></body></html>
'@

$files["frontend\css\style.css"] = @'
:root{font-family:Inter,Segoe UI,Arial,sans-serif;color:#172033;background:#f4f7fb;font-synthesis:none}*{box-sizing:border-box}body{margin:0;min-height:100vh}a{color:#1769aa;text-decoration:none}a:hover{text-decoration:underline}.topbar{height:auto;min-height:70px;background:#fff;border-bottom:1px solid #e4eaf2;padding:16px max(5vw,20px);display:flex;align-items:center;justify-content:space-between;gap:20px}.brand{font-size:22px;font-weight:800;color:#172033}.brand span{color:#1683c5}.topbar nav{display:flex;align-items:center;gap:22px;flex-wrap:wrap}.link-button{border:0;background:none;color:#1769aa;font:inherit;cursor:pointer}.hero{max-width:1120px;margin:70px auto 55px;padding:0 24px;display:grid;grid-template-columns:1.5fr 1fr;gap:50px;align-items:center}.eyebrow{font-size:12px;letter-spacing:2px;font-weight:800;color:#1683c5}.hero h1{font-size:clamp(38px,5vw,60px);line-height:1.06;margin:12px 0}.hero p{font-size:17px;line-height:1.7;color:#637086}.hero-card,.card{background:#fff;border:1px solid #e4eaf2;border-radius:18px;padding:28px;box-shadow:0 12px 35px #1b34500b}.hero-icon{width:58px;height:58px;border-radius:16px;background:#e7f5ff;color:#1683c5;font-size:38px;text-align:center}.grid{display:grid;gap:18px}.grid.three{max-width:1070px;margin:0 auto 55px;padding:0 24px;grid-template-columns:repeat(3,1fr)}.grid.two{grid-template-columns:repeat(2,1fr)}.card p{color:#657186;line-height:1.6}.actions{display:flex;gap:12px;flex-wrap:wrap;margin-top:22px}.button{display:inline-flex;justify-content:center;align-items:center;background:#087fbd;color:#fff;border:0;border-radius:9px;padding:12px 19px;font-size:15px;font-weight:700;cursor:pointer;text-decoration:none}.button:hover{background:#06699e;text-decoration:none}.button.secondary{background:#e8f2f9;color:#17638f}.button.full{width:100%;margin-top:10px}.auth-wrap{min-height:100vh;display:grid;place-items:center;padding:28px}.auth{width:min(100%,480px)}.auth h1{margin:28px 0 8px}.auth>p{color:#657186}label{display:block;font-weight:650;font-size:14px;margin:14px 0}input,select,textarea{display:block;width:100%;margin-top:7px;border:1px solid #d6deea;border-radius:8px;padding:12px;font:inherit;background:#fff;color:#172033}input:focus,select:focus,textarea:focus{outline:2px solid #9bd8f4;border-color:#1683c5}.container{max-width:1120px;margin:42px auto;padding:0 24px}.container.narrow{max-width:720px}.page-heading{display:flex;justify-content:space-between;align-items:center;gap:18px;margin-bottom:24px}.data-list{display:grid;gap:14px}.data-card{background:#fff;border:1px solid #e1e8f0;border-radius:13px;padding:18px}.data-card h3{margin:0 0 8px}.data-card p{margin:6px 0;color:#657186;line-height:1.5}.data-card .actions{margin-top:14px}.status{display:inline-block;padding:5px 9px;border-radius:20px;background:#eef2f7;font-size:12px;font-weight:750;text-transform:uppercase}.status.pending{background:#fff3d9;color:#9b6500}.status.accepted{background:#e2f2ff;color:#12699e}.status.completed{background:#e2f7eb;color:#167344}.status.cancelled{background:#ffe8e8;color:#a33333}.message{min-height:22px;color:#a33333;font-weight:600}.stat{background:#fff;border:1px solid #e1e8f0;border-radius:14px;padding:20px}.stat strong{display:block;font-size:30px;color:#087fbd}footer{text-align:center;color:#8490a2;padding:35px}.empty{color:#718096;padding:20px;background:#fff;border-radius:12px}@media(max-width:760px){.topbar{align-items:flex-start;flex-direction:column}.topbar nav{gap:12px}.hero{grid-template-columns:1fr;margin:38px auto}.grid.three,.grid.two{grid-template-columns:1fr}.page-heading{align-items:flex-start;flex-direction:column}.container{margin:24px auto}.auth-wrap{padding:15px}}
'@

$files["frontend\js\app.js"] = @'
const API = "/api";
let csrfToken = null;

async function getCsrf() {
  const response = await fetch(`${API}/csrf-token`, { credentials: "same-origin" });
  const data = await response.json();
  if (!response.ok) throw new Error(data.error || "Unable to initialise secure session");
  csrfToken = data.csrf_token;
}

async function api(path, options = {}) {
  if (!csrfToken && !["GET", "HEAD"].includes((options.method || "GET").toUpperCase())) await getCsrf();
  const headers = { ...(options.headers || {}) };
  if (options.body && !(options.body instanceof FormData)) headers["Content-Type"] = "application/json";
  if (csrfToken && !["GET", "HEAD"].includes((options.method || "GET").toUpperCase())) headers["X-CSRF-Token"] = csrfToken;
  const response = await fetch(`${API}${path}`, { credentials: "same-origin", ...options, headers });
  const type = response.headers.get("content-type") || "";
  const data = type.includes("application/json") ? await response.json() : await response.text();
  if (!response.ok) throw new Error(data.error || data.message || `Request failed (${response.status})`);
  return data;
}

const $ = (selector) => document.querySelector(selector);
const showMessage = (text, good = false) => {
  const el = $("#message");
  if (el) { el.textContent = text; el.style.color = good ? "#167344" : "#a33333"; }
};
const formData = (form) => Object.fromEntries(new FormData(form).entries());
const esc = (value) => String(value ?? "").replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const status = (s) => `<span class="status ${esc(String(s || "").toLowerCase())}">${esc(s || "unknown")}</span>`;

function bookingCard(b, role) {
  const id = b.id ?? b.booking_id;
  const state = String(b.status || "pending").toLowerCase();
  let details = `<p><b>Issue:</b> ${esc(b.problem_type)}</p><p><b>Address:</b> ${esc(b.address)}</p><p><b>Customer:</b> ${esc(b.user_name || "")}</p><p><b>Phone:</b> ${esc(b.registered_phone || b.user_phone || "")}</p>`;
  let actions = "";
  if (role === "user" && ["pending", "accepted"].includes(state)) actions = `<button class="button secondary" data-action="cancel-user" data-id="${esc(id)}">Cancel booking</button>`;
  if (role === "staff" && state === "pending") actions = `<button class="button" data-action="accept" data-id="${esc(id)}">Accept job</button>`;
  if (role === "staff" && state === "accepted") actions = `<button class="button" data-action="resolve" data-id="${esc(id)}">Send completion OTP</button><form class="inline-form" data-complete-id="${esc(id)}"><input name="otp" placeholder="Customer OTP" maxlength="6" required><button class="button secondary">Complete job</button></form><button class="button secondary" data-action="release" data-id="${esc(id)}">Release job</button>`;
  if (role === "admin" && ["pending", "accepted"].includes(state)) actions = `<button class="button secondary" data-action="admin-cancel" data-id="${esc(id)}">Cancel booking</button>`;
  return `<article class="data-card"><div class="page-heading"><h3>Booking #${esc(id)}</h3>${status(state)}</div>${details}<p><b>Created:</b> ${esc(b.created_at || "")}</p><div class="actions">${actions}</div></article>`;
}

async function loadUserBookings(target, limit) {
  const data = await api("/user/bookings");
  const rows = data.bookings || [];
  $(target).innerHTML = rows.length ? rows.slice(0, limit || rows.length).map(b => bookingCard(b, "user")).join("") : '<p class="empty">No bookings yet.</p>';
}

async function init() {
  const page = document.body.dataset.page;
  try { await getCsrf(); } catch (e) { showMessage(e.message); }

  const bind = (id, fn) => { const el = document.getElementById(id); if (el) el.addEventListener("submit", async e => { e.preventDefault(); try { await fn(el); } catch (err) { showMessage(err.message); } }); };

  bind("register-form", async f => {
    const d = formData(f);
    if (d.password !== d.confirm_password) throw new Error("Passwords do not match.");
    const r = await api("/user/register", {method:"POST", body:JSON.stringify(d)});
    showMessage(r.message, true); location.href = "/pages/user/verify-otp.html";
  });
  bind("verify-form", async f => {
    const r = await api("/user/verify-otp", {method:"POST", body:JSON.stringify(formData(f))});
    showMessage(r.message, true); location.href = "/pages/user/login.html";
  });
  $("#resend-user-otp")?.addEventListener("click", async () => { try { const r=await api("/user/resend-otp",{method:"POST",body:"{}"}); showMessage(r.message,true); } catch(e){showMessage(e.message);} });
  bind("user-login-form", async f => { const r=await api("/user/login",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); location.href="/pages/user/dashboard.html"; });
  bind("staff-login-form", async f => { const r=await api("/staff/login",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); location.href="/pages/staff/dashboard.html"; });
  bind("admin-login-form", async f => { const r=await api("/admin/login",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); location.href="/pages/admin/dashboard.html"; });

  bind("booking-form", async f => { const r=await api("/user/bookings",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(`${r.message} Booking ID: ${r.booking_id}`,true); f.reset(); });
  bind("staff-register-form", async f => { const r=await api("/admin/staff/register",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); });
  bind("staff-verify-form", async f => { const r=await api("/admin/staff/verify-otp",{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); f.reset(); loadStaff(); });

  if (page === "user-dashboard") {
    try { const me=await api("/user/me"); $("#welcome-name").textContent=me.user.name; await loadUserBookings("#dashboard-bookings",5); }
    catch(e){showMessage(e.message); if(e.message.includes("Authentication")) location.href="/pages/user/login.html";}
  }
  if (page === "user-bookings") { try { await loadUserBookings("#all-bookings"); } catch(e){showMessage(e.message);} }
  if (page === "staff-dashboard") {
    try {
      const d=await api("/staff/dashboard");
      $("#staff-stats").innerHTML=Object.entries(d.stats||{}).map(([k,v])=>`<div class="stat"><strong>${esc(v)}</strong>${esc(k)}</div>`).join("");
      $("#pending-bookings").innerHTML=(d.bookings||[]).length?d.bookings.map(b=>bookingCard(b,"staff")).join(""):'<p class="empty">No pending requests.</p>';
    } catch(e){showMessage(e.message);}
  }
  if (page === "staff-jobs") { try { const d=await api("/staff/jobs"); $("#staff-jobs").innerHTML=(d.jobs||[]).length?d.jobs.map(b=>bookingCard(b,"staff")).join(""):'<p class="empty">No jobs assigned.</p>'; } catch(e){showMessage(e.message);} }
  if (page === "admin-dashboard") { try { const d=await api("/admin/dashboard"); $("#admin-stats").innerHTML=Object.entries(d.stats||{}).map(([k,v])=>`<div class="stat"><strong>${esc(v)}</strong>${esc(k)}</div>`).join(""); } catch(e){showMessage(e.message);} }
  if (page === "admin-staff") loadStaff();
  if (page === "admin-bookings") { try { const d=await api("/admin/bookings"); $("#admin-bookings").innerHTML=(d.bookings||[]).length?d.bookings.map(b=>bookingCard(b,"admin")).join(""):'<p class="empty">No bookings.</p>'; } catch(e){showMessage(e.message);} }
}

async function loadStaff() {
  try {
    const d=await api("/admin/staff");
    $("#staff-list").innerHTML=(d.staff||[]).length?d.staff.map(s=>`<article class="data-card"><h3>${esc(s.name)}</h3><p>${esc(s.email)} · ${esc(s.phone)}</p><p>${esc(s.specialization||"General")}</p><button class="button secondary" data-action="delete-staff" data-id="${esc(s.id)}">Delete staff</button></article>`).join(""):'<p class="empty">No staff registered.</p>';
  } catch(e){showMessage(e.message);}
}

document.addEventListener("click", async e => {
  const b=e.target.closest("[data-action]"); if(!b) return;
  const id=b.dataset.id, action=b.dataset.action;
  try {
    let r;
    if(action==="cancel-user") r=await api(`/user/bookings/${id}/cancel`,{method:"POST",body:"{}"});
    if(action==="accept") r=await api(`/staff/bookings/${id}/accept`,{method:"POST",body:"{}"});
    if(action==="resolve") r=await api(`/staff/bookings/${id}/resolve`,{method:"POST",body:"{}"});
    if(action==="release") r=await api(`/staff/bookings/${id}/release`,{method:"POST",body:"{}"});
    if(action==="admin-cancel") r=await api(`/admin/bookings/${id}/cancel`,{method:"POST",body:"{}"});
    if(action==="delete-staff") r=await api(`/admin/staff/${id}`,{method:"DELETE"});
    showMessage(r.message,true); location.reload();
  } catch(err){showMessage(err.message);}
});

document.addEventListener("submit", async e => {
  const f=e.target.closest("[data-complete-id]"); if(!f) return;
  e.preventDefault();
  try { const r=await api(`/staff/bookings/${f.dataset.completeId}/complete`,{method:"POST",body:JSON.stringify(formData(f))}); showMessage(r.message,true); location.reload(); }
  catch(err){showMessage(err.message);}
});

async function logout(role) {
  try { await api(`/${role}/logout`,{method:"POST",body:"{}"}); location.href=role==="user"?"/pages/user/login.html":role==="staff"?"/pages/staff/login.html":"/pages/admin/login.html"; }
  catch(e){showMessage(e.message);}
}
document.getElementById("user-logout")?.addEventListener("click",()=>logout("user"));
document.getElementById("staff-logout")?.addEventListener("click",()=>logout("staff"));
document.getElementById("admin-logout")?.addEventListener("click",()=>logout("admin"));
document.addEventListener("DOMContentLoaded", init);
'@

$files["frontend\nginx.conf"] = @'
server {
    listen 80;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;

    location /api/ {
        proxy_pass http://backend:5000/api/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location / {
        try_files $uri $uri/ =404;
    }
}
'@

$files["frontend\Dockerfile"] = @'
FROM nginx:1.27-alpine
COPY . /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
'@

foreach ($entry in $files.GetEnumerator()) {
    $parent = Split-Path $entry.Key -Parent
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    Set-Content -Path $entry.Key -Value $entry.Value -Encoding UTF8
    Write-Host "Created: $($entry.Key)" -ForegroundColor Green
}

Write-Host "`nFrontend files populated." -ForegroundColor Green
Write-Host "This is an initial frontend integration. Backend API contracts must be tested before claiming feature completion." -ForegroundColor Yellow
