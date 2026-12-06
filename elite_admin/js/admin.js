const API = window.location.origin + '/api';
let token = localStorage.getItem('admin_token');
let currentUser = JSON.parse(localStorage.getItem('admin_user') || 'null');
let currentPage = 'dashboard';

const STATUS_AR = {
  pending: 'بالانتظار', accepted: 'تم القبول',
  cutting: 'قيد القص', delivering: 'قيد التوصيل', delivered: 'وصلت'
};
const CAT_AR = { neutral: 'محايدة', warm: 'دافئة', cold: 'باردة' };

const ALL_PERMS = [
  { key: 'dashboard', label: 'لوحة التحكم', icon: 'bi-grid-1x2-fill' },
  { key: 'orders', label: 'الطلبات', icon: 'bi-bag-fill' },
  { key: 'fabrics', label: 'الأقمشة', icon: 'bi-palette-fill' },
  { key: 'inventory', label: 'المخزون', icon: 'bi-box-seam-fill' },
  { key: 'customers', label: 'الزبائن', icon: 'bi-people-fill' },
  { key: 'banners', label: 'البنرات', icon: 'bi-images' },
  { key: 'notifications', label: 'الإشعارات', icon: 'bi-bell-fill' },
  { key: 'employees', label: 'الموظفين', icon: 'bi-person-gear' },
];

function hasPerm(perm) {
  if (!currentUser) return false;
  if (currentUser.role === 'admin') return true;
  return (currentUser.permissions || []).includes(perm);
}

// --- Auth ---
async function apiFetch(url, opts = {}) {
  opts.headers = { ...opts.headers, 'Authorization': `Bearer ${token}` };
  if (opts.body && typeof opts.body === 'string') opts.headers['Content-Type'] = 'application/json';
  const r = await fetch(API + url, opts);
  if (r.status === 401) { logout(); throw new Error('unauthorized'); }
  if (r.status === 403) {
    const d = await r.json().catch(() => ({}));
    alert(d.error || 'ليس لديك صلاحية');
    throw new Error('forbidden');
  }
  return r;
}

window.addEventListener('DOMContentLoaded', async () => {
  if (token && currentUser) showApp();
  else {
    showLogin();
    try {
      const r = await fetch(API + '/admin/setup-check');
      const d = await r.json();
      if (d.needsSetup) {
        document.getElementById('setupForm').style.display = 'block';
        document.getElementById('loginForm').style.display = 'none';
      }
    } catch {}
  }
});

function showLogin() {
  document.getElementById('loginScreen').style.display = 'flex';
  document.getElementById('mainApp').style.display = 'none';
}

function showApp() {
  document.getElementById('loginScreen').style.display = 'none';
  document.getElementById('mainApp').style.display = 'block';
  buildSidebar();
  const first = getFirstPage();
  navigate(first);
}

function getFirstPage() {
  if (hasPerm('dashboard')) return 'dashboard';
  if (hasPerm('orders')) return 'orders';
  for (const p of ALL_PERMS) { if (hasPerm(p.key)) return p.key; }
  return 'dashboard';
}

function buildSidebar() {
  const nav = document.getElementById('sidebarNav');
  const name = document.getElementById('sidebarUserName');
  const role = document.getElementById('sidebarUserRole');
  if (name) name.textContent = currentUser ? currentUser.name : '';
  if (role) role.textContent = currentUser && currentUser.role === 'admin' ? 'مدير' : 'موظف';

  nav.innerHTML = ALL_PERMS
    .filter(p => hasPerm(p.key))
    .map(p => `<li onclick="navigate('${p.key}')"><i class="bi ${p.icon}"></i><span>${p.label}</span></li>`)
    .join('');
}

async function login() {
  const username = document.getElementById('loginUsername').value;
  const password = document.getElementById('loginPassword').value;
  try {
    const r = await fetch(API + '/admin/login', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password })
    });
    const data = await r.json();
    if (!r.ok) { showError(data.error); return; }
    token = data.token;
    currentUser = data.user;
    localStorage.setItem('admin_token', token);
    localStorage.setItem('admin_user', JSON.stringify(currentUser));
    showApp();
  } catch { showError('خطأ في الاتصال'); }
}

async function setupAdmin() {
  const name = document.getElementById('setupName').value;
  const username = document.getElementById('setupUsername').value;
  const password = document.getElementById('setupPassword').value;
  try {
    const r = await fetch(API + '/admin/setup', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name, username, password })
    });
    if (r.ok) { document.getElementById('setupForm').style.display = 'none'; showError('تم إنشاء الحساب، سجل الدخول الآن'); }
    else { const d = await r.json(); showError(d.error); }
  } catch { showError('خطأ في الاتصال'); }
}

function showError(msg) {
  const el = document.getElementById('loginError');
  el.textContent = msg; el.style.display = 'block';
  setTimeout(() => el.style.display = 'none', 4000);
}

function logout() {
  token = null; currentUser = null;
  localStorage.removeItem('admin_token');
  localStorage.removeItem('admin_user');
  showLogin();
}

// --- Navigation ---
function navigate(page) {
  currentPage = page;
  document.querySelectorAll('.sidebar-nav li').forEach(li => li.classList.remove('active'));
  const items = document.querySelectorAll('.sidebar-nav li');
  const visiblePerms = ALL_PERMS.filter(p => hasPerm(p.key));
  const idx = visiblePerms.findIndex(p => p.key === page);
  if (idx >= 0 && items[idx]) items[idx].classList.add('active');

  const loaders = {
    dashboard: loadDashboard, fabrics: loadFabrics, orders: loadOrders,
    customers: loadCustomers, inventory: loadInventory, banners: loadBanners,
    notifications: loadNotifications, employees: loadEmployees
  };
  if (loaders[page]) loaders[page]();
}

// --- Dashboard ---
async function loadDashboard() {
  try {
    const r = await apiFetch('/admin/dashboard');
    const d = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <h2 class="page-title">لوحة التحكم</h2>
      <div class="row g-3 mb-4">
        ${statCard('bi-bag-fill', d.totalOrders, 'إجمالي الطلبات', '#DBEAFE', '#1E40AF')}
        ${statCard('bi-clock-fill', d.pendingOrders, 'بالانتظار', '#FEF3C7', '#92400E')}
        ${statCard('bi-people-fill', d.totalCustomers, 'الزبائن', '#D1FAE5', '#065F46')}
        ${statCard('bi-palette-fill', d.totalFabrics, 'الأقمشة', '#FED7AA', '#C2410C')}
      </div>
      <div class="card-custom">
        <div class="card-header-custom">آخر الطلبات</div>
        <div style="overflow-x:auto">
          <table class="table-custom">
            <thead><tr><th>#</th><th>الزبون</th><th>الحالة</th><th>التاريخ</th></tr></thead>
            <tbody>${d.recentOrders.map(o => `
              <tr style="cursor:pointer" onclick="viewOrder(${o.id})">
                <td>${o.id}</td><td>${esc(o.customer_name)}</td>
                <td><span class="badge-status badge-${o.status}">${STATUS_AR[o.status]}</span></td>
                <td>${new Date(o.created_at).toLocaleDateString('ar')}</td>
              </tr>`).join('')}</tbody>
          </table>
        </div>
      </div>`;
  } catch {}
}

function statCard(icon, value, label, bg, color) {
  return `<div class="col-6 col-md-3"><div class="stat-card">
    <div class="stat-icon" style="background:${bg};color:${color}"><i class="bi ${icon}"></i></div>
    <div class="stat-value">${value}</div><div class="stat-label">${label}</div>
  </div></div>`;
}

// --- Fabrics ---
let fabricsList = [];
async function loadFabrics() {
  try {
    const r = await apiFetch('/admin/fabrics');
    fabricsList = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="page-title mb-0">الأقمشة</h2>
        <button class="btn btn-primary" onclick="openFabricModal()"><i class="bi bi-plus-lg"></i> إضافة</button>
      </div>
      <div class="card-custom"><div style="overflow-x:auto">
        <table class="table-custom">
          <thead><tr><th>الاسم</th><th>التصنيف</th><th>الحالة</th><th></th><th></th></tr></thead>
          <tbody>${fabricsList.map(f => `
            <tr>
              <td><strong>${esc(f.name_ar)}</strong></td>
              <td>${CAT_AR[f.category] || f.category}</td>
              <td>${f.is_active ? '<span class="badge bg-success">فعال</span>' : '<span class="badge bg-secondary">معطل</span>'}</td>
              <td><button class="btn btn-sm btn-accent" onclick="loadColors(${f.id},'${esc(f.name_ar)}')"><i class="bi bi-droplet-fill"></i> الألوان</button></td>
              <td>
                <button class="btn btn-sm btn-outline-primary" onclick="editFabric(${f.id})"><i class="bi bi-pencil"></i></button>
                <button class="btn btn-sm btn-outline-danger" onclick="deleteFabric(${f.id})"><i class="bi bi-trash"></i></button>
              </td>
            </tr>`).join('')}</tbody>
        </table>
      </div></div>`;
  } catch {}
}

function openFabricModal(fabric) {
  document.getElementById('fabricId').value = fabric ? fabric.id : '';
  document.getElementById('fabricNameAr').value = fabric ? fabric.name_ar : '';
  document.getElementById('fabricName').value = fabric ? fabric.name : '';
  document.getElementById('fabricDesc').value = fabric ? (fabric.description_ar || '') : '';
  document.getElementById('fabricCategory').value = fabric ? fabric.category : 'neutral';
  document.getElementById('fabricModalTitle').textContent = fabric ? 'تعديل قماش' : 'إضافة قماش';
  new bootstrap.Modal(document.getElementById('fabricModal')).show();
}

function editFabric(id) {
  const f = fabricsList.find(x => x.id === id);
  if (f) openFabricModal(f);
}

async function saveFabric() {
  const id = document.getElementById('fabricId').value;
  let imageUrl = null;
  const fileInput = document.getElementById('fabricImage');
  if (fileInput.files.length > 0) {
    const fd = new FormData(); fd.append('image', fileInput.files[0]);
    const ur = await apiFetch('/upload', { method: 'POST', body: fd });
    const ud = await ur.json(); imageUrl = ud.url;
  }
  const body = {
    name: document.getElementById('fabricName').value,
    name_ar: document.getElementById('fabricNameAr').value,
    description_ar: document.getElementById('fabricDesc').value,
    category: document.getElementById('fabricCategory').value,
    image_url: imageUrl || (id ? fabricsList.find(x => x.id == id)?.image_url : null),
    is_active: true
  };
  if (id) await apiFetch(`/admin/fabrics/${id}`, { method: 'PUT', body: JSON.stringify(body) });
  else await apiFetch('/admin/fabrics', { method: 'POST', body: JSON.stringify(body) });
  bootstrap.Modal.getInstance(document.getElementById('fabricModal')).hide();
  loadFabrics();
}

async function deleteFabric(id) {
  if (!confirm('هل تريد حذف هذا القماش؟')) return;
  await apiFetch(`/admin/fabrics/${id}`, { method: 'DELETE' });
  loadFabrics();
}

// --- Colors ---
let colorsList = [];
async function loadColors(fabricId, fabricName) {
  try {
    const r = await apiFetch(`/admin/fabrics/${fabricId}/colors`);
    colorsList = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
          <button class="btn btn-sm btn-outline-secondary" onclick="loadFabrics()"><i class="bi bi-arrow-right"></i> رجوع</button>
          <h2 class="page-title" style="margin:8px 0 0">ألوان ${esc(fabricName)}</h2>
        </div>
        <button class="btn btn-primary" onclick="openColorModal(${fabricId})"><i class="bi bi-plus-lg"></i> إضافة</button>
      </div>
      <div class="row g-3">${colorsList.map(c => `
        <div class="col-6 col-md-4 col-lg-3">
          <div class="card-custom" style="padding:16px;text-align:center">
            ${c.image_url ? `<img src="${c.image_url}" style="width:100%;height:100px;object-fit:cover;border-radius:12px;margin-bottom:8px">` :
              `<div style="width:100%;height:100px;border-radius:12px;background:${c.hex_color};margin-bottom:8px"></div>`}
            <div style="font-weight:700">${esc(c.name_ar)}</div>
            <div class="text-muted" style="font-size:13px">${c.code}</div>
            <div style="font-size:13px;margin:4px 0">${c.stock_meters > 0 ? `<span class="text-success">${c.stock_meters} م</span>` : '<span class="text-danger">غير متوفر</span>'}</div>
            <div class="d-flex gap-1 justify-content-center mt-2">
              <button class="btn btn-sm btn-outline-primary" onclick="editColor(${c.id},${fabricId})"><i class="bi bi-pencil"></i></button>
              <button class="btn btn-sm btn-outline-danger" onclick="deleteColor(${c.id},${fabricId},'${esc(fabricName)}')"><i class="bi bi-trash"></i></button>
            </div>
          </div>
        </div>`).join('')}</div>`;
  } catch {}
}

function openColorModal(fabricId, color) {
  document.getElementById('colorId').value = color ? color.id : '';
  document.getElementById('colorFabricId').value = fabricId;
  document.getElementById('colorNameAr').value = color ? color.name_ar : '';
  document.getElementById('colorCode').value = color ? color.code : '';
  document.getElementById('colorHex').value = color ? color.hex_color : '#CCCCCC';
  document.getElementById('colorStock').value = color ? color.stock_meters : '';
  document.getElementById('colorMinOrder').value = color ? color.min_order_meters : 1;
  document.getElementById('colorModalTitle').textContent = color ? 'تعديل لون' : 'إضافة لون';
  new bootstrap.Modal(document.getElementById('colorModal')).show();
}

function editColor(colorId, fabricId) {
  const c = colorsList.find(x => x.id === colorId);
  if (c) openColorModal(fabricId, c);
}

async function saveColor() {
  const id = document.getElementById('colorId').value;
  const fabricId = document.getElementById('colorFabricId').value;
  let imageUrl = null;
  const fileInput = document.getElementById('colorImage');
  if (fileInput.files.length > 0) {
    const fd = new FormData(); fd.append('image', fileInput.files[0]);
    const ur = await apiFetch('/upload', { method: 'POST', body: fd });
    const ud = await ur.json(); imageUrl = ud.url;
  }
  const body = {
    fabric_id: parseInt(fabricId),
    name_ar: document.getElementById('colorNameAr').value,
    code: document.getElementById('colorCode').value,
    hex_color: document.getElementById('colorHex').value,
    stock_meters: parseFloat(document.getElementById('colorStock').value),
    min_order_meters: parseFloat(document.getElementById('colorMinOrder').value),
    image_url: imageUrl || (id ? colorsList.find(x => x.id == id)?.image_url : null),
    is_active: true
  };
  if (id) await apiFetch(`/admin/colors/${id}`, { method: 'PUT', body: JSON.stringify(body) });
  else await apiFetch('/admin/colors', { method: 'POST', body: JSON.stringify(body) });
  bootstrap.Modal.getInstance(document.getElementById('colorModal')).hide();
  const f = fabricsList.find(x => x.id == fabricId);
  loadColors(fabricId, f ? f.name_ar : '');
}

async function deleteColor(id, fabricId, fabricName) {
  if (!confirm('هل تريد حذف هذا اللون؟')) return;
  await apiFetch(`/admin/colors/${id}`, { method: 'DELETE' });
  loadColors(fabricId, fabricName);
}

// --- Orders ---
async function loadOrders() {
  try {
    const r = await apiFetch('/admin/orders');
    const orders = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <h2 class="page-title">الطلبات</h2>
      <div class="d-flex gap-2 mb-3 flex-wrap">
        <button class="btn btn-sm btn-primary" onclick="filterOrders('')">الكل</button>
        ${Object.entries(STATUS_AR).map(([k,v]) => `<button class="btn btn-sm btn-outline-primary" onclick="filterOrders('${k}')">${v}</button>`).join('')}
      </div>
      <div class="card-custom"><div style="overflow-x:auto">
        <table class="table-custom">
          <thead><tr><th>#</th><th>الزبون</th><th>الهاتف</th><th>الحالة</th><th>التاريخ</th><th></th></tr></thead>
          <tbody id="ordersBody">${orders.map(o => orderRow(o)).join('')}</tbody>
        </table>
      </div></div>`;
  } catch {}
}

function orderRow(o) {
  return `<tr>
    <td>${o.id}</td><td>${esc(o.customer_name)}</td><td>${esc(o.customer_phone)}</td>
    <td><select class="status-select" onchange="updateOrderStatus(${o.id},this.value)">
      ${Object.entries(STATUS_AR).map(([k,v]) => `<option value="${k}" ${o.status===k?'selected':''}>${v}</option>`).join('')}
    </select></td>
    <td>${new Date(o.created_at).toLocaleDateString('ar')}</td>
    <td><button class="btn btn-sm btn-outline-primary" onclick="viewOrder(${o.id})"><i class="bi bi-eye"></i></button></td>
  </tr>`;
}

async function filterOrders(status) {
  const url = status ? `/admin/orders?status=${status}` : '/admin/orders';
  const r = await apiFetch(url);
  const orders = await r.json();
  document.getElementById('ordersBody').innerHTML = orders.map(o => orderRow(o)).join('');
}

async function updateOrderStatus(id, status) {
  await apiFetch(`/admin/orders/${id}/status`, { method: 'PUT', body: JSON.stringify({ status }) });
}

async function viewOrder(id) {
  const r = await apiFetch(`/admin/orders/${id}`);
  const o = await r.json();
  document.getElementById('orderModalId').textContent = o.id;
  document.getElementById('orderModalBody').innerHTML = `
    <div class="row mb-3">
      <div class="col-6"><strong>الزبون:</strong> ${esc(o.customer_name)}</div>
      <div class="col-6"><strong>الهاتف:</strong> ${esc(o.customer_phone)}</div>
      <div class="col-12 mt-2"><strong>العنوان:</strong> ${esc(o.customer_address)}</div>
      <div class="col-6 mt-2"><strong>الحالة:</strong> <span class="badge-status badge-${o.status}">${STATUS_AR[o.status]}</span></div>
    </div>
    <table class="table-custom">
      <thead><tr><th>القماش</th><th>اللون</th><th>الكود</th><th>الأمتار</th></tr></thead>
      <tbody>${(o.items||[]).map(i => `
        <tr><td>${esc(i.fabric_name)}</td><td>${esc(i.color_name)}</td><td>${i.color_code}</td>
        <td>${i.meters} م</td></tr>`).join('')}</tbody>
    </table>
    ${o.notes ? `<div class="mt-3"><strong>ملاحظات:</strong> ${esc(o.notes)}</div>` : ''}`;
  new bootstrap.Modal(document.getElementById('orderModal')).show();
}

// --- Customers ---
async function loadCustomers() {
  try {
    const r = await apiFetch('/admin/customers');
    const customers = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <h2 class="page-title">الزبائن</h2>
      <div class="card-custom"><div style="overflow-x:auto">
        <table class="table-custom">
          <thead><tr><th>#</th><th>الاسم</th><th>الهاتف</th><th>العنوان</th><th>الطلبات</th><th>التسجيل</th></tr></thead>
          <tbody>${customers.map(c => `
            <tr><td>${c.id}</td><td>${esc(c.name)}</td><td>${esc(c.phone)}</td>
            <td style="max-width:200px">${esc(c.address)}</td>
            <td>${c.order_count}</td>
            <td>${new Date(c.created_at).toLocaleDateString('ar')}</td></tr>`).join('')}</tbody>
        </table>
      </div></div>`;
  } catch {}
}

// --- Inventory ---
async function loadInventory() {
  try {
    const r = await apiFetch('/admin/inventory');
    const items = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <h2 class="page-title">المخزون</h2>
      <div class="card-custom"><div style="overflow-x:auto">
        <table class="table-custom">
          <thead><tr><th>اللون</th><th>القماش</th><th>الكود</th><th>المخزون (م)</th><th>مؤشر</th></tr></thead>
          <tbody>${items.map(i => {
            const pct = Math.min(100, (i.stock_meters / 300) * 100);
            const cls = pct < 20 ? 'stock-low' : pct < 50 ? 'stock-medium' : 'stock-high';
            return `<tr>
              <td><span class="color-swatch" style="background:${i.hex_color}"></span> ${esc(i.name_ar)}</td>
              <td>${esc(i.fabric_name)}</td><td>${i.code}</td>
              <td>${i.stock_meters > 0 ? i.stock_meters + ' م' : '<span class="text-danger">نفذ</span>'}</td>
              <td><div class="stock-bar"><div class="stock-bar-fill ${cls}" style="width:${pct}%"></div></div></td>
            </tr>`;
          }).join('')}</tbody>
        </table>
      </div></div>`;
  } catch {}
}

// --- Banners ---
let bannersList = [];
async function loadBanners() {
  try {
    const r = await apiFetch('/admin/banners');
    bannersList = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="page-title mb-0">البنرات</h2>
        <button class="btn btn-primary" onclick="openBannerModal()"><i class="bi bi-plus-lg"></i> إضافة</button>
      </div>
      <div class="row g-3">${bannersList.map(b => `
        <div class="col-12 col-md-6">
          <div class="card-custom" style="padding:0;overflow:hidden">
            <img src="${b.image_url}" style="width:100%;height:160px;object-fit:cover">
            <div style="padding:14px;display:flex;justify-content:space-between;align-items:center">
              <div>
                <div style="font-weight:700">${esc(b.title || 'بدون عنوان')}</div>
                <div class="text-muted" style="font-size:13px">${b.is_active ? '<span class="text-success">فعال</span>' : '<span class="text-danger">معطل</span>'}</div>
              </div>
              <div class="d-flex gap-1">
                <button class="btn btn-sm btn-outline-primary" onclick="editBanner(${b.id})"><i class="bi bi-pencil"></i></button>
                <button class="btn btn-sm btn-outline-danger" onclick="deleteBanner(${b.id})"><i class="bi bi-trash"></i></button>
              </div>
            </div>
          </div>
        </div>`).join('')}</div>`;
  } catch {}
}

function openBannerModal(banner) {
  document.getElementById('bannerId').value = banner ? banner.id : '';
  document.getElementById('bannerTitle').value = banner ? (banner.title || '') : '';
  document.getElementById('bannerSort').value = banner ? banner.sort_order : 0;
  if (banner && banner.image_url) {
    document.getElementById('bannerPreview').style.display = 'block';
    document.getElementById('bannerPreviewImg').src = banner.image_url;
  } else {
    document.getElementById('bannerPreview').style.display = 'none';
  }
  document.getElementById('bannerImage').value = '';
  document.getElementById('bannerModalTitle').textContent = banner ? 'تعديل بنر' : 'إضافة بنر';
  new bootstrap.Modal(document.getElementById('bannerModal')).show();
}

function editBanner(id) {
  const b = bannersList.find(x => x.id === id);
  if (b) openBannerModal(b);
}

async function saveBanner() {
  const id = document.getElementById('bannerId').value;
  let imageUrl = null;
  const fileInput = document.getElementById('bannerImage');
  if (fileInput.files.length > 0) {
    const fd = new FormData(); fd.append('image', fileInput.files[0]);
    const ur = await apiFetch('/upload', { method: 'POST', body: fd });
    const ud = await ur.json(); imageUrl = ud.url;
  }
  if (!id && !imageUrl) { alert('يجب رفع صورة للبنر'); return; }
  const body = {
    title: document.getElementById('bannerTitle').value || null,
    image_url: imageUrl || (id ? bannersList.find(x => x.id == id)?.image_url : null),
    sort_order: parseInt(document.getElementById('bannerSort').value) || 0,
    is_active: true
  };
  if (id) await apiFetch(`/admin/banners/${id}`, { method: 'PUT', body: JSON.stringify(body) });
  else await apiFetch('/admin/banners', { method: 'POST', body: JSON.stringify(body) });
  bootstrap.Modal.getInstance(document.getElementById('bannerModal')).hide();
  loadBanners();
}

async function deleteBanner(id) {
  if (!confirm('هل تريد حذف هذا البنر؟')) return;
  await apiFetch(`/admin/banners/${id}`, { method: 'DELETE' });
  loadBanners();
}

// --- Notifications ---
async function loadNotifications() {
  try {
    const [statsRes, historyRes] = await Promise.all([
      apiFetch('/notifications/stats'),
      apiFetch('/notifications/history')
    ]);
    const stats = await statsRes.json();
    const history = await historyRes.json();

    document.getElementById('pageContent').innerHTML = `
      <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="page-title mb-0">الإشعارات</h2>
        <button class="btn btn-primary" onclick="openNotificationModal()"><i class="bi bi-send-fill"></i> إرسال إشعار</button>
      </div>
      <div class="row g-3 mb-4">
        ${statCard('bi-phone-fill', stats.total, 'أجهزة مسجلة', '#DBEAFE', '#1E40AF')}
        ${statCard('bi-android2', stats.android, 'أندرويد', '#D1FAE5', '#065F46')}
        ${statCard('bi-apple', stats.ios, 'آيفون', '#F3E8FF', '#6B21A8')}
      </div>
      <div class="card-custom">
        <div class="card-header-custom">سجل الإشعارات</div>
        <div style="overflow-x:auto">
          <table class="table-custom">
            <thead><tr><th>العنوان</th><th>النص</th><th>الهدف</th><th>وصلت</th><th>التاريخ</th></tr></thead>
            <tbody>${history.length === 0 ? '<tr><td colspan="5" class="text-center text-muted" style="padding:30px">لا توجد إشعارات بعد</td></tr>' :
              history.map(n => `
              <tr>
                <td><strong>${esc(n.title)}</strong></td>
                <td style="max-width:200px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(n.body)}</td>
                <td>${n.target === 'all' ? '<span class="badge bg-primary">الكل</span>' :
                  `<span class="badge bg-info">${esc(n.target_user_name || 'مستخدم')}</span>`}</td>
                <td><span class="badge bg-success">${n.sent_count}</span></td>
                <td>${new Date(n.created_at).toLocaleDateString('ar')}</td>
              </tr>`).join('')}</tbody>
          </table>
        </div>
      </div>`;
  } catch (err) {
    document.getElementById('pageContent').innerHTML = `
      <h2 class="page-title">الإشعارات</h2>
      <div class="alert alert-warning">خدمة الإشعارات غير متاحة. تأكد من إعداد Firebase.</div>`;
  }
}

async function openNotificationModal() {
  try {
    const r = await apiFetch('/admin/customers');
    const customers = await r.json();
    document.getElementById('notifUserId').innerHTML = customers.map(c => `<option value="${c.id}">${esc(c.name)} - ${c.phone}</option>`).join('');
  } catch {}
  document.getElementById('notifTarget').value = 'all';
  document.getElementById('notifTitle').value = '';
  document.getElementById('notifBody').value = '';
  document.getElementById('notifUserDiv').style.display = 'none';
  new bootstrap.Modal(document.getElementById('notificationModal')).show();
}

function toggleNotifUser() {
  document.getElementById('notifUserDiv').style.display = document.getElementById('notifTarget').value === 'user' ? 'block' : 'none';
}

async function sendNotification() {
  const title = document.getElementById('notifTitle').value.trim();
  const body = document.getElementById('notifBody').value.trim();
  const target = document.getElementById('notifTarget').value;
  const targetUserId = target === 'user' ? document.getElementById('notifUserId').value : null;
  if (!title || !body) { alert('العنوان والنص مطلوبان'); return; }
  try {
    const payload = { title, body };
    if (targetUserId) payload.target_user_id = parseInt(targetUserId);
    const r = await apiFetch('/notifications/send', { method: 'POST', body: JSON.stringify(payload) });
    const data = await r.json();
    if (!r.ok) { alert(data.error || 'فشل الإرسال'); return; }
    bootstrap.Modal.getInstance(document.getElementById('notificationModal')).hide();
    alert(`تم الإرسال! وصل إلى ${data.sent} جهاز`);
    loadNotifications();
  } catch {}
}

// --- Employees ---
let employeesList = [];
async function loadEmployees() {
  try {
    const r = await apiFetch('/admin/employees');
    employeesList = await r.json();
    document.getElementById('pageContent').innerHTML = `
      <div class="d-flex justify-content-between align-items-center mb-4">
        <h2 class="page-title mb-0">الموظفين والمدراء</h2>
        <button class="btn btn-primary" onclick="openEmployeeModal()"><i class="bi bi-plus-lg"></i> حساب جديد</button>
      </div>
      <div class="card-custom"><div style="overflow-x:auto">
        <table class="table-custom">
          <thead><tr><th>الاسم</th><th>المستخدم</th><th>الصلاحية</th><th>الصلاحيات</th><th>الحالة</th><th></th></tr></thead>
          <tbody>${employeesList.map(e => `
            <tr>
              <td><strong>${esc(e.name)}</strong></td>
              <td>${esc(e.username)}</td>
              <td>${e.role === 'admin' ? '<span class="badge bg-danger">مدير</span>' : '<span class="badge bg-info">موظف</span>'}</td>
              <td>${e.role === 'admin' ? 'جميع الصلاحيات' : (e.permissions || []).map(p => {
                const found = ALL_PERMS.find(x => x.key === p);
                return found ? `<span class="badge bg-secondary" style="margin:2px">${found.label}</span>` : '';
              }).join('')}</td>
              <td>${e.is_active ? '<span class="text-success">فعال</span>' : '<span class="text-danger">معطل</span>'}</td>
              <td>
                <button class="btn btn-sm btn-outline-primary" onclick="editEmployee(${e.id})"><i class="bi bi-pencil"></i></button>
                ${e.id !== currentUser.id ? `<button class="btn btn-sm btn-outline-danger" onclick="deleteEmployee(${e.id})"><i class="bi bi-trash"></i></button>` : ''}
              </td>
            </tr>`).join('')}</tbody>
        </table>
      </div></div>`;
  } catch {}
}

function openEmployeeModal(emp) {
  document.getElementById('empId').value = emp ? emp.id : '';
  document.getElementById('empName').value = emp ? emp.name : '';
  document.getElementById('empUsername').value = emp ? emp.username : '';
  document.getElementById('empPassword').value = '';
  document.getElementById('empRole').value = emp ? emp.role : 'employee';
  document.getElementById('empActive').checked = emp ? emp.is_active : true;
  document.getElementById('empModalTitle').textContent = emp ? 'تعديل حساب' : 'حساب جديد';
  document.getElementById('empPassHint').style.display = emp ? 'block' : 'none';

  const perms = emp && emp.permissions ? emp.permissions : [];
  ALL_PERMS.filter(p => p.key !== 'employees').forEach(p => {
    const cb = document.getElementById('perm_' + p.key);
    if (cb) cb.checked = perms.includes(p.key);
  });
  toggleEmpRole();
  new bootstrap.Modal(document.getElementById('employeeModal')).show();
}

function editEmployee(id) {
  const e = employeesList.find(x => x.id === id);
  if (e) openEmployeeModal(e);
}

function toggleEmpRole() {
  const isAdmin = document.getElementById('empRole').value === 'admin';
  document.getElementById('permissionsDiv').style.display = isAdmin ? 'none' : 'block';
}

async function saveEmployee() {
  const id = document.getElementById('empId').value;
  const name = document.getElementById('empName').value.trim();
  const username = document.getElementById('empUsername').value.trim();
  const password = document.getElementById('empPassword').value;
  const role = document.getElementById('empRole').value;
  const is_active = document.getElementById('empActive').checked;

  if (!name || !username) { alert('الاسم واسم المستخدم مطلوبان'); return; }
  if (!id && !password) { alert('كلمة المرور مطلوبة'); return; }

  const permissions = [];
  if (role !== 'admin') {
    ALL_PERMS.filter(p => p.key !== 'employees').forEach(p => {
      const cb = document.getElementById('perm_' + p.key);
      if (cb && cb.checked) permissions.push(p.key);
    });
  }

  const body = { name, role, permissions, is_active };
  if (password) body.password = password;

  try {
    if (id) {
      await apiFetch(`/admin/employees/${id}`, { method: 'PUT', body: JSON.stringify(body) });
    } else {
      body.username = username;
      await apiFetch('/admin/employees', { method: 'POST', body: JSON.stringify(body) });
    }
    bootstrap.Modal.getInstance(document.getElementById('employeeModal')).hide();
    loadEmployees();
  } catch {}
}

async function deleteEmployee(id) {
  if (!confirm('هل تريد تعطيل هذا الحساب؟')) return;
  await apiFetch(`/admin/employees/${id}`, { method: 'DELETE' });
  loadEmployees();
}

// --- Utility ---
function esc(str) {
  if (!str) return '';
  return str.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;').replace(/'/g,'&#39;');
}
