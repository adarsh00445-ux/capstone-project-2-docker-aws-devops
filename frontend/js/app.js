const API = "/api";
let csrfToken = null;

async function getCsrf() {
  const response = await fetch(`${API}/csrf-token`, {
    credentials: "same-origin"
  });

  const data = await response.json();

  if (!response.ok) {
    throw new Error(data.error || "Unable to initialise secure session");
  }

  csrfToken = data.csrf_token;
}

async function api(path, options = {}) {
  const method = (options.method || "GET").toUpperCase();

  if (!csrfToken && !["GET", "HEAD"].includes(method)) {
    await getCsrf();
  }

  const headers = { ...(options.headers || {}) };

  if (options.body && !(options.body instanceof FormData)) {
    headers["Content-Type"] = "application/json";
  }

  if (csrfToken && !["GET", "HEAD"].includes(method)) {
    headers["X-CSRF-Token"] = csrfToken;
  }

  const response = await fetch(`${API}${path}`, {
    credentials: "same-origin",
    ...options,
    headers
  });

  const type = response.headers.get("content-type") || "";

  const data = type.includes("application/json")
    ? await response.json()
    : await response.text();

  if (!response.ok) {
    throw new Error(
      data.error || data.message || `Request failed (${response.status})`
    );
  }

  return data;
}


const $ = (selector) => document.querySelector(selector);

const showMessage = (text, good = false) => {
  const el = $("#message");

  if (el) {
    el.textContent = text;
    el.style.color = good ? "#167344" : "#a33333";
  }
};

const formData = (form) =>
  Object.fromEntries(new FormData(form).entries());

const esc = (value) =>
  String(value ?? "").replace(/[&<>"']/g, c => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;"
  }[c]));

const status = (s) =>
  `<span class="status ${esc(String(s || "").toLowerCase())}">${esc(s || "unknown")}</span>`;


function bookingCard(b, role) {
  const id = b.id ?? b.booking_id;
  const state = String(b.status || "pending").toLowerCase();

  let details = `
    <p><b>Issue:</b> ${esc(b.problem_type)}</p>
    <p><b>Address:</b> ${esc(b.address)}</p>
    <p><b>Customer:</b> ${esc(b.user_name || "")}</p>
    <p><b>Phone:</b> ${esc(b.registered_phone || b.user_phone || "")}</p>
  `;

  let actions = "";

  if (role === "user" && ["pending", "accepted"].includes(state)) {
    actions = `
      <button class="button secondary"
        data-action="cancel-user"
        data-id="${esc(id)}">
        Cancel booking
      </button>
    `;
  }

  if (role === "staff" && state === "pending") {
    actions = `
      <button class="button"
        data-action="accept"
        data-id="${esc(id)}">
        Accept job
      </button>
    `;
  }

  if (role === "staff" && state === "accepted") {
    actions = `
      <button class="button"
        data-action="resolve"
        data-id="${esc(id)}">
        Send completion OTP
      </button>

      <form class="inline-form" data-complete-id="${esc(id)}">
        <input name="otp" placeholder="Customer OTP" maxlength="6" required>
        <button class="button secondary">Complete job</button>
      </form>

      <button class="button secondary"
        data-action="release"
        data-id="${esc(id)}">
        Release job
      </button>
    `;
  }

  if (role === "admin" && ["pending", "accepted"].includes(state)) {
    actions = `
      <button class="button secondary"
        data-action="admin-cancel"
        data-id="${esc(id)}">
        Cancel booking
      </button>
    `;
  }

  return `
    <article class="data-card">
      <div class="page-heading">
        <h3>Booking #${esc(id)}</h3>
        ${status(state)}
      </div>
      ${details}
      <p><b>Created:</b> ${esc(b.created_at || "")}</p>
      <div class="actions">${actions}</div>
    </article>
  `;
}


async function loadUserBookings(target, limit) {
  const data = await api("/user/bookings");
  const rows = data.bookings || [];

  $(target).innerHTML = rows.length
    ? rows.slice(0, limit || rows.length)
        .map(b => bookingCard(b, "user")).join("")
    : '<p class="empty">No bookings yet.</p>';
}


async function loadStaff() {
  try {
    const data = await api("/admin/staff");
    const staff = data.staff || [];

    $("#staff-list").innerHTML = staff.length
      ? staff.map(s => {
          const active = Boolean(s.is_active);

          const actionButton = active
            ? `
              <button class="button secondary"
                data-action="deactivate-staff"
                data-id="${esc(s.id)}">
                Deactivate
              </button>
            `
            : `
              <button class="button"
                data-action="reactivate-staff"
                data-id="${esc(s.id)}">
                Reactivate
              </button>
            `;

          return `
            <article class="data-card">
              <div class="page-heading">
                <h3>${esc(s.name)}</h3>
                ${status(active ? "Active" : "Inactive")}
              </div>

              <p>${esc(s.email)} &middot; ${esc(s.phone)}</p>
              <p>Specialization: ${esc(s.specialization || "General")}</p>
              <p>Completed jobs: ${esc(s.jobs_completed ?? 0)}</p>

              <div class="actions">
                ${actionButton}

                <button class="button secondary"
                  data-action="delete-staff"
                  data-id="${esc(s.id)}">
                  Delete
                </button>
              </div>
            </article>
          `;
        }).join("")
      : '<p class="empty">No staff registered.</p>';

  } catch (error) {
    showMessage(error.message);
  }
}


async function init() {
  const page = document.body.dataset.page;

  try {
    await getCsrf();
  } catch (error) {
    showMessage(error.message);
  }

  const bind = (id, fn) => {
    const el = document.getElementById(id);

    if (el) {
      el.addEventListener("submit", async e => {
        e.preventDefault();

        try {
          await fn(el);
        } catch (error) {
          showMessage(error.message);
        }
      });
    }
  };


  bind("register-form", async f => {
    const data = formData(f);

    if (data.password !== data.confirm_password) {
      throw new Error("Passwords do not match.");
    }

    const result = await api("/user/register", {
      method: "POST",
      body: JSON.stringify(data)
    });

    showMessage(result.message, true);
    location.href = "/pages/user/verify-otp.html";
  });


  bind("verify-form", async f => {
    const result = await api("/user/verify-otp", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
    location.href = "/pages/user/login.html";
  });


  $("#resend-user-otp")?.addEventListener("click", async () => {
    try {
      const result = await api("/user/resend-otp", {
        method: "POST",
        body: "{}"
      });

      showMessage(result.message, true);
    } catch (error) {
      showMessage(error.message);
    }
  });


  bind("user-login-form", async f => {
    const result = await api("/user/login", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
    location.href = "/pages/user/dashboard.html";
  });


  bind("staff-login-form", async f => {
    const result = await api("/staff/login", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
    location.href = "/pages/staff/dashboard.html";
  });


  bind("admin-login-form", async f => {
    const result = await api("/admin/login", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
    location.href = "/pages/admin/dashboard.html";
  });


  bind("booking-form", async f => {
    const result = await api("/user/bookings", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(
      `${result.message} Booking ID: ${result.booking_id}`,
      true
    );

    f.reset();
  });


  bind("staff-register-form", async f => {
    const result = await api("/admin/staff/register", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
  });


  bind("staff-verify-form", async f => {
    const result = await api("/admin/staff/verify-otp", {
      method: "POST",
      body: JSON.stringify(formData(f))
    });

    showMessage(result.message, true);
    f.reset();
    loadStaff();
  });


  if (page === "user-dashboard") {
    try {
      const me = await api("/user/me");

      $("#welcome-name").textContent = me.user.name;

      await loadUserBookings("#dashboard-bookings", 5);

    } catch (error) {
      showMessage(error.message);

      if (error.message.includes("Authentication")) {
        location.href = "/pages/user/login.html";
      }
    }
  }


  if (page === "user-bookings") {
    try {
      await loadUserBookings("#all-bookings");
    } catch (error) {
      showMessage(error.message);
    }
  }


  if (page === "staff-dashboard") {
    try {
      const data = await api("/staff/dashboard");

      $("#staff-stats").innerHTML =
        Object.entries(data.stats || {})
          .map(([key, value]) => `
            <div class="stat">
              <strong>${esc(value)}</strong>
              ${esc(key)}
            </div>
          `).join("");

      $("#pending-bookings").innerHTML =
        (data.bookings || []).length
          ? data.bookings.map(b => bookingCard(b, "staff")).join("")
          : '<p class="empty">No pending requests.</p>';

    } catch (error) {
      showMessage(error.message);

      if (error.message.includes("Authentication")) {
        location.href = "/pages/staff/login.html";
      }
    }
  }


  if (page === "staff-jobs") {
    try {
      const data = await api("/staff/jobs");

      $("#staff-jobs").innerHTML =
        (data.jobs || []).length
          ? data.jobs.map(b => bookingCard(b, "staff")).join("")
          : '<p class="empty">No jobs assigned.</p>';

    } catch (error) {
      showMessage(error.message);
    }
  }


  if (page === "admin-dashboard") {
    try {
      const data = await api("/admin/dashboard");

      $("#admin-stats").innerHTML =
        Object.entries(data.stats || {})
          .map(([key, value]) => `
            <div class="stat">
              <strong>${esc(value)}</strong>
              ${esc(key)}
            </div>
          `).join("");

    } catch (error) {
      showMessage(error.message);
    }
  }


  if (page === "admin-staff") {
    await loadStaff();
  }


  if (page === "admin-bookings") {
    try {
      const data = await api("/admin/bookings");

      $("#admin-bookings").innerHTML =
        (data.bookings || []).length
          ? data.bookings.map(b => bookingCard(b, "admin")).join("")
          : '<p class="empty">No bookings.</p>';

    } catch (error) {
      showMessage(error.message);
    }
  }
}


// BUTTON ACTIONS
document.addEventListener("click", async e => {
  const button = e.target.closest("[data-action]");

  if (!button) return;

  const id = button.dataset.id;
  const action = button.dataset.action;

  try {
    let result;

    if (action === "cancel-user") {
      result = await api(`/user/bookings/${id}/cancel`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "accept") {
      result = await api(`/staff/bookings/${id}/accept`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "resolve") {
      result = await api(`/staff/bookings/${id}/resolve`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "release") {
      result = await api(`/staff/bookings/${id}/release`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "admin-cancel") {
      result = await api(`/admin/bookings/${id}/cancel`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "deactivate-staff") {
      result = await api(`/admin/staff/${id}/deactivate`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "reactivate-staff") {
      result = await api(`/admin/staff/${id}/reactivate`, {
        method: "POST",
        body: "{}"
      });
    }

    if (action === "delete-staff") {
      const confirmed = confirm(
        "Permanently delete this mechanic? This cannot be undone."
      );

      if (!confirmed) return;

      result = await api(`/admin/staff/${id}`, {
        method: "DELETE"
      });
    }

    showMessage(result.message, true);

    if (action.includes("staff")) {
      await loadStaff();
    } else {
      location.reload();
    }

  } catch (error) {
    showMessage(error.message);
  }
});


// COMPLETE JOB WITH CUSTOMER OTP
document.addEventListener("submit", async e => {
  const form = e.target.closest("[data-complete-id]");

  if (!form) return;

  e.preventDefault();

  try {
    const result = await api(
      `/staff/bookings/${form.dataset.completeId}/complete`,
      {
        method: "POST",
        body: JSON.stringify(formData(form))
      }
    );

    showMessage(result.message, true);
    location.reload();

  } catch (error) {
    showMessage(error.message);
  }
});


// LOGOUT
async function logout(role) {
  try {
    await api(`/${role}/logout`, {
      method: "POST",
      body: "{}"
    });

    location.href = role === "user"
      ? "/pages/user/login.html"
      : role === "staff"
        ? "/pages/staff/login.html"
        : "/pages/admin/login.html";

  } catch (error) {
    showMessage(error.message);
  }
}


document.getElementById("user-logout")
  ?.addEventListener("click", () => logout("user"));

document.getElementById("staff-logout")
  ?.addEventListener("click", () => logout("staff"));

document.getElementById("admin-logout")
  ?.addEventListener("click", () => logout("admin"));


document.addEventListener("DOMContentLoaded", init);