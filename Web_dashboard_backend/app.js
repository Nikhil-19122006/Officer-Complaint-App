const initialComplaints = [
  {
    id: "AG-8821",
    reporter: "Dr. Amelia Vance",
    location: "Sector 4 (Residential Dome B)",
    sector: "Sector 4",
    gravityLevel: "-0.42g",
    status: "unsolved",
    date: "2026-06-04 12:30",
    coordinates: "LAT: 45.928° N, LNG: 122.341° W, ALT: +14.2m",
    description: "Entire living room furniture has drifted to the ceiling. Citizen's cat is currently orbiting the ceiling fan. Heavy objects like a marble coffee table are suspended 1.5 meters off the ground and spinning slowly. Stabilizer dampers required immediately to prevent structural cracking.",
    telemetry: { frequency: "18.4 Hz", harmonics: "STRETCHED [CLASS 2]" }
  },
  {
    id: "AG-1042",
    reporter: "Marcus Finch",
    location: "Sector 12 (Industrial Storage)",
    sector: "Sector 12",
    gravityLevel: "-0.95g",
    status: "unsolved",
    date: "2026-06-04 11:15",
    coordinates: "LAT: 47.102° N, LNG: 120.893° W, ALT: +8.5m",
    description: "Liquid cargo (hydraulic fluid) leaked and is now forming floating spherical globs of blue oil in the air. Two warehouse crew members are stranded on top of a floating shipping container. Structural integrity compromised due to loss of surface adhesion.",
    telemetry: { frequency: "35.1 Hz", harmonics: "CRITICAL SHIFT [CLASS 4]" }
  },
  {
    id: "AG-5309",
    reporter: "Officer Jenkins",
    location: "Sector 7 (Market Square)",
    sector: "Sector 7",
    gravityLevel: "0.00g",
    status: "solved",
    date: "2026-06-03 18:45",
    coordinates: "LAT: 45.901° N, LNG: 122.302° W, ALT: 0.0m",
    description: "Gravitational inversion in a local noodle shop. Broth was floating out of bowls and noodles dangling in mid-air. Sector stabilizer team deployed and successfully recalibrated the local gravity field generator to standard 1.0g.",
    telemetry: { frequency: "0.0 Hz", harmonics: "NOMINAL EQUILIBRIUM" }
  },
  {
    id: "AG-2914",
    reporter: "Sylvia Chen",
    location: "Sector 3 (Hydroponic Gardens)",
    sector: "Sector 3",
    gravityLevel: "-0.20g",
    status: "unsolved",
    date: "2026-06-04 09:00",
    coordinates: "LAT: 45.889° N, LNG: 122.390° W, ALT: +4.1m",
    description: "Tomato plants are detaching from nutrient beds and drifting upwards, causing extensive root damage. Mist from water sprayers is producing a rising condensation cloud at the greenhouse ceiling, threatening electric lighting grids.",
    telemetry: { frequency: "9.2 Hz", harmonics: "MODERATE FLUCTUATION" }
  },
  {
    id: "AG-7420",
    reporter: "Chief Engineer Vaxx",
    location: "Sector 9 (Power Grid Core)",
    sector: "Sector 9",
    gravityLevel: "+0.05g",
    status: "solved",
    date: "2026-06-02 23:10",
    coordinates: "LAT: 46.002° N, LNG: 122.112° W, ALT: 0.0m",
    description: "Minor floatation of high-pressure coolant valves during nuclear reactor venting. Valves were secured using manual override couplers, and gravity dampers were successfully engaged. No injuries or contamination reported.",
    telemetry: { frequency: "0.0 Hz", harmonics: "NOMINAL EQUILIBRIUM" }
  }
];
// --- APP STATE ---
const state = {
  officerId: "AG-451",
  currentView: "login",
  selectedComplaintId: null,
  complaints: [...initialComplaints],
  filters: {
    search: "",
    sector: "all",
    status: "all"
  }
};
// --- DOM ELEMENTS CACHE ---
const elements = {
  // Views
  viewLogin: document.getElementById("view-login"),
  viewDashboard: document.getElementById("view-dashboard"),
  viewDetail: document.getElementById("view-detail"),
  
  // Login Page
  loginForm: document.getElementById("login-form"),
  officerIdInput: document.getElementById("officer-id"),
  accessKeyInput: document.getElementById("access-key"),
  btnLogin: document.getElementById("btn-login"),
  btnText: document.querySelector("#btn-login .btn-text"),
  btnLoader: document.querySelector("#btn-login .btn-loader"),
  // Dashboard Page
  displayOfficerId: document.getElementById("display-officer-id"),
  detailDisplayOfficerId: document.getElementById("detail-display-officer-id"),
  btnLogout: document.getElementById("btn-logout"),
  systemTime: document.getElementById("system-time"),
  metricTotal: document.getElementById("metric-total"),
  metricActive: document.getElementById("metric-active"),
  metricStabilized: document.getElementById("metric-stabilized"),
  metricPressure: document.getElementById("metric-pressure"),
  metricPressureStatus: document.getElementById("metric-pressure-status"),
  searchInput: document.getElementById("search-input"),
  clearSearchBtn: document.getElementById("clear-search-btn"),
  filterSector: document.getElementById("filter-sector"),
  filterStatus: document.getElementById("filter-status"),
  complaintsTableBody: document.getElementById("complaints-table-body"),
  tableEmptyState: document.getElementById("table-empty-state"),
  navSectorsBtn: document.getElementById("nav-sectors-btn"),
  navLogsBtn: document.getElementById("nav-logs-btn"),
  // Detail Page
  btnBackDashboard: document.getElementById("btn-back-dashboard"),
  btnBackNav: document.querySelector(".btn-back-nav"),
  detailAnomalyId: document.getElementById("detail-anomaly-id"),
  detailStatusBadge: document.getElementById("detail-status-badge"),
  detailReporter: document.getElementById("detail-reporter"),
  detailLocation: document.getElementById("detail-location"),
  detailTimestamp: document.getElementById("detail-timestamp"),
  detailCoordinates: document.getElementById("detail-coordinates"),
  detailDescription: document.getElementById("detail-description"),
  telemetryCanvas: document.getElementById("telemetry-canvas"),
  telemetryGValue: document.getElementById("telemetry-g-value"),
  telemetryFreq: document.getElementById("telemetry-freq"),
  telemetryHarmonics: document.getElementById("telemetry-harmonics"),
  statusToggle: document.getElementById("status-toggle"),
  statusToggleText: document.getElementById("status-toggle-text"),
  btnDeployTeam: document.getElementById("btn-deploy-team"),
  actionTerminal: document.getElementById("action-terminal"),
  // Background Canvas
  bgCanvas: document.getElementById("background-canvas")
};
// --- SYSTEM INITIALIZATION ---
document.addEventListener("DOMContentLoaded", () => {
  initSystemTime();
  initBackgroundCanvas();
  initEventListeners();
  
  // Render Lucide Icons initially
  lucide.createIcons();
});
// --- CLOCK MODULE ---
function initSystemTime() {
  function updateClock() {
    const now = new Date();
    const hrs = String(now.getHours()).padStart(2, '0');
    const mins = String(now.getMinutes()).padStart(2, '0');
    const secs = String(now.getSeconds()).padStart(2, '0');
    elements.systemTime.textContent = `${hrs}:${mins}:${secs}`;
  }
  updateClock();
  setInterval(updateClock, 1000);
}
// --- VIEW SWAPPER ROUTER ---
function switchView(viewName) {
  state.currentView = viewName;
  
  // Deactivate all views
  document.querySelectorAll(".view").forEach(view => {
    view.classList.remove("active");
  });
  if (viewName === "login") {
    elements.viewLogin.classList.add("active");
    stopTelemetryCanvas();
  } else if (viewName === "dashboard") {
    elements.viewDashboard.classList.add("active");
    renderDashboard();
    stopTelemetryCanvas();
  } else if (viewName === "detail") {
    elements.viewDetail.classList.add("active");
    renderDetailView();
  }
  // Refresh icons for newly active sections
  lucide.createIcons();
}
// --- EVENT LISTENERS REGISTRATION ---
function initEventListeners() {
  // Login Form Submit
  elements.loginForm.addEventListener("submit", (e) => {
    e.preventDefault();
    handleLogin();
  });
  // Logout Button
  elements.btnLogout.addEventListener("click", () => {
    switchView("login");
  });
  // Table Search Input
  elements.searchInput.addEventListener("input", (e) => {
    state.filters.search = e.target.value.trim().toLowerCase();
    
    if (state.filters.search) {
      elements.clearSearchBtn.classList.remove("hidden");
    } else {
      elements.clearSearchBtn.classList.add("hidden");
    }
    
    renderComplaintsTable();
  });
  // Clear Search
  elements.clearSearchBtn.addEventListener("click", () => {
    elements.searchInput.value = "";
    state.filters.search = "";
    elements.clearSearchBtn.classList.add("hidden");
    renderComplaintsTable();
  });
  // Sector Dropdown Filter
  elements.filterSector.addEventListener("change", (e) => {
    state.filters.sector = e.target.value;
    renderComplaintsTable();
  });
  // Status Dropdown Filter
  elements.filterStatus.addEventListener("change", (e) => {
    state.filters.status = e.target.value;
    renderComplaintsTable();
  });
  // Back to Dashboard buttons
  elements.btnBackDashboard.addEventListener("click", () => {
    switchView("dashboard");
  });
  elements.btnBackNav.addEventListener("click", (e) => {
    e.preventDefault();
    switchView("dashboard");
  });
  // Status Toggle (Detail view)
  elements.statusToggle.addEventListener("change", (e) => {
    handleStatusToggle(e.target.checked);
  });
  // Deploy Stabilizer Team Button
  elements.btnDeployTeam.addEventListener("click", () => {
    simulateStabilizerDeployment();
  });
  // Sidebar mock alerts
  elements.navSectorsBtn.addEventListener("click", (e) => {
    e.preventDefault();
    alert("Navigating to live Sector Map... (Simulated Module Locked)");
  });
  elements.navLogsBtn.addEventListener("click", (e) => {
    e.preventDefault();
    alert("Retrieving Master Facility logs... (Module Locked: Administrator Access Only)");
  });
}
// --- ACTION LOGIC ---
// Login Simulation
function handleLogin() {
  const enteredId = elements.officerIdInput.value.trim();
  
  // Set officer identity in state
  state.officerId = enteredId || "AG-451";
  elements.displayOfficerId.textContent = state.officerId;
  elements.detailDisplayOfficerId.textContent = state.officerId;
  // Show loading spinner
  elements.btnText.classList.add("hidden");
  elements.btnLoader.classList.remove("hidden");
  elements.btnLogin.disabled = true;
  // Simulate decryption and lock bypass sequence
  setTimeout(() => {
    elements.btnText.classList.remove("hidden");
    elements.btnLoader.classList.add("hidden");
    elements.btnLogin.disabled = false;
    
    // Reset login inputs
    elements.officerIdInput.value = "";
    elements.accessKeyInput.value = "";
    // Load main dashboard
    switchView("dashboard");
  }, 1200);
}
// Toggle Anomaly Status
function handleStatusToggle(isChecked) {
  const currentComplaint = state.complaints.find(c => c.id === state.selectedComplaintId);
  if (!currentComplaint) return;
  if (isChecked) {
    // Solved
    currentComplaint.status = "solved";
    currentComplaint.gravityLevel = "1.00g";
    currentComplaint.telemetry.frequency = "0.0 Hz";
    currentComplaint.telemetry.harmonics = "NOMINAL EQUILIBRIUM";
    
    logToTerminal("MITIGATION SUCCESS: Gravitational dampeners locked at 1.00g.", "success");
    logToTerminal("GRID STATUS: Nominal gravity gradient restored. Sector field stabilized.", "success");
  } else {
    // Unsolved
    currentComplaint.status = "unsolved";
    // Restore initial values
    const backup = initialComplaints.find(c => c.id === currentComplaint.id);
    currentComplaint.gravityLevel = backup.gravityLevel;
    currentComplaint.telemetry.frequency = backup.telemetry.frequency;
    currentComplaint.telemetry.harmonics = backup.telemetry.harmonics;
    logToTerminal("WARNING: Gravitational dampeners disengaged! Field fluctuating.", "warning");
    logToTerminal(`ANOMALY ALERT: Vector gravity collapsed to ${currentComplaint.gravityLevel}`, "warning");
  }
  // Rerender the active telemetry UI elements
  updateDetailTelemetryUI(currentComplaint);
  
  // Update metric counts dynamically
  updateDashboardMetrics();
}
// Deploy Stabilizer Team Simulation
let isDeploying = false;
function simulateStabilizerDeployment() {
  if (isDeploying) return;
  
  const currentComplaint = state.complaints.find(c => c.id === state.selectedComplaintId);
  if (!currentComplaint) return;
  isDeploying = true;
  elements.btnDeployTeam.disabled = true;
  elements.btnDeployTeam.querySelector("span").textContent = "DEPLOYING TEAM...";
  
  logToTerminal(`INITIATING MITIGATION SEQUENCE FOR ${currentComplaint.id}...`, "info");
  
  // Sequential terminal logs simulation
  setTimeout(() => {
    logToTerminal(`[UNIT-A] Stabilizer response team dispatched to: ${currentComplaint.sector}`, "info");
  }, 800);
  setTimeout(() => {
    logToTerminal(`[UNIT-A] Positioning heavy magnetic damper anchors at target coordinates...`, "info");
    logToTerminal(`[UNIT-A] Sector telemetry reading: ${currentComplaint.gravityLevel} - Anchors deployed.`, "warning");
  }, 2200);
  setTimeout(() => {
    logToTerminal(`[SYSTEM] Counter-gravity flux matrix engaged. Commencing stabilization...`, "info");
  }, 3500);
  setTimeout(() => {
    // Auto-toggle status to Solved
    elements.statusToggle.checked = true;
    handleStatusToggle(true);
    elements.btnDeployTeam.disabled = false;
    elements.btnDeployTeam.querySelector("span").textContent = "DEPLOY STABILIZER TEAM";
    isDeploying = false;
  }, 4800);
}
// Append log line to action terminal
function logToTerminal(message, type = "info") {
  const line = document.createElement("div");
  line.className = `terminal-line ${type}`;
  
  const time = new Date();
  const timestamp = `${String(time.getHours()).padStart(2, '0')}:${String(time.getMinutes()).padStart(2, '0')}:${String(time.getSeconds()).padStart(2, '0')}`;
  
  line.textContent = `[${timestamp}] ${message}`;
  elements.actionTerminal.appendChild(line);
  
  // Scroll to bottom
  elements.actionTerminal.scrollTop = elements.actionTerminal.scrollHeight;
}
// --- RENDERING MODULES ---
// Main Dashboard Renderer
function renderDashboard() {
  updateDashboardMetrics();
  renderComplaintsTable();
  startAtmosphericOscillator();
}
// Compute Metrics & Update KPI Cards
function updateDashboardMetrics() {
  const total = state.complaints.length;
  const active = state.complaints.filter(c => c.status === "unsolved").length;
  const stabilized = state.complaints.filter(c => c.status === "solved").length;
  elements.metricTotal.textContent = total;
  elements.metricActive.textContent = active;
  elements.metricStabilized.textContent = stabilized;
}
// Fake Atmospheric pressure noise simulator
let pressureIntervalId = null;
function startAtmosphericOscillator() {
  if (pressureIntervalId) clearInterval(pressureIntervalId);
  
  function oscillatePressure() {
    // Oscillate between 98.15% and 98.35%
    const base = 98.25;
    const offset = Math.sin(Date.now() / 3000) * 0.1;
    const pressure = (base + offset).toFixed(2);
    
    elements.metricPressure.textContent = `${pressure}%`;
    
    if (offset > 0.07) {
      elements.metricPressureStatus.textContent = "MINOR ELEVATION";
      elements.metricPressureStatus.className = "metric-footer text-amber pulsing-amber-text";
    } else if (offset < -0.07) {
      elements.metricPressureStatus.textContent = "MINOR DEPRESSION";
      elements.metricPressureStatus.className = "metric-footer text-blue";
    } else {
      elements.metricPressureStatus.textContent = "NOMINAL";
      elements.metricPressureStatus.className = "metric-footer text-dimmed";
    }
  }
  oscillatePressure();
  pressureIntervalId = setInterval(oscillatePressure, 500);
}
// Render Table matching filters
function renderComplaintsTable() {
  const tbody = elements.complaintsTableBody;
  tbody.innerHTML = "";
  const filtered = state.complaints.filter(c => {
    // Search filter
    const matchesSearch = c.id.toLowerCase().includes(state.filters.search) ||
                          c.reporter.toLowerCase().includes(state.filters.search) ||
                          c.location.toLowerCase().includes(state.filters.search);
    // Sector filter
    const matchesSector = state.filters.sector === "all" || c.sector === state.filters.sector;
    // Status filter
    const matchesStatus = state.filters.status === "all" || c.status === state.filters.status;
    return matchesSearch && matchesSector && matchesStatus;
  });
  if (filtered.length === 0) {
    elements.tableEmptyState.classList.remove("hidden");
  } else {
    elements.tableEmptyState.classList.add("hidden");
  }
  filtered.forEach(c => {
    const tr = document.createElement("tr");
    tr.className = c.status; // unsolved or solved
    
    // Status badge HTML
    const badgeText = c.status === "solved" ? "STABILIZED" : "UNSOLVED";
    
    tr.innerHTML = `
      <td class="anomaly-id-cell">${c.id}</td>
      <td>${c.reporter}</td>
      <td>${c.sector}</td>
      <td class="gravity-level-cell ${c.status === "solved" ? "text-green" : "text-amber"}">${c.gravityLevel}</td>
      <td>
        <span class="status-badge ${c.status}">${badgeText}</span>
      </td>
      <td class="timestamp-cell font-mono text-xs">${c.date}</td>
    `;
    // Row Click leads to Details view
    tr.addEventListener("click", () => {
      state.selectedComplaintId = c.id;
      switchView("detail");
    });
    tbody.appendChild(tr);
  });
}
// Render Full-Page Complaint Detail
function renderDetailView() {
  const currentComplaint = state.complaints.find(c => c.id === state.selectedComplaintId);
  if (!currentComplaint) {
    switchView("dashboard");
    return;
  }
  // Populate basic text fields
  elements.detailAnomalyId.textContent = currentComplaint.id;
  elements.detailReporter.textContent = currentComplaint.reporter;
  elements.detailLocation.textContent = currentComplaint.location;
  elements.detailTimestamp.textContent = currentComplaint.date;
  elements.detailCoordinates.textContent = currentComplaint.coordinates;
  elements.detailDescription.value = currentComplaint.description;
  // Toggle switch position initialization
  elements.statusToggle.checked = currentComplaint.status === "solved";
  updateDetailTelemetryUI(currentComplaint);
  // Clear mitigation shell console
  elements.actionTerminal.innerHTML = "";
  
  // Print initial telemetry reports to console shell
  logToTerminal(`SYSTEM: Scanning telemetry records for vector ${currentComplaint.id}...`, "info");
  if (currentComplaint.status === "solved") {
    logToTerminal(`SYSTEM: Field status reported STABILIZED. Current force: 1.00g`, "success");
    logToTerminal(`SYSTEM: Gravitational dampener anchors active in sector.`, "success");
  } else {
    logToTerminal(`WARNING: Ambient gravity fields collapsed! Sensor value: ${currentComplaint.gravityLevel}`, "warning");
    logToTerminal(`WARNING: Harmonic spatial distortion rate: ${currentComplaint.telemetry.frequency}`, "warning");
    logToTerminal(`ACTION REQUIRED: Deploy stabilizer unit to anchor field boundaries.`, "info");
  }
  // Start Telemetry canvas oscilloscope drawing
  startTelemetryCanvas(currentComplaint);
}
// Subroutine to update telemetry text details
function updateDetailTelemetryUI(complaint) {
  // Update status badge
  const badgeText = complaint.status === "solved" ? "STABILIZED" : "UNSOLVED";
  elements.detailStatusBadge.textContent = badgeText;
  elements.detailStatusBadge.className = `status-badge ${complaint.status}`;
  // Update Telemetry labels
  elements.telemetryGValue.textContent = complaint.gravityLevel;
  elements.telemetryFreq.textContent = complaint.telemetry.frequency;
  elements.telemetryHarmonics.textContent = complaint.telemetry.harmonics;
  // Color text readouts depending on gravity levels
  if (complaint.status === "solved") {
    elements.telemetryGValue.className = "text-green";
    elements.statusToggleText.textContent = "STABILIZED";
    elements.statusToggleText.className = "toggle-label text-green font-mono";
  } else {
    elements.telemetryGValue.className = "text-amber pulsing-amber-text";
    elements.statusToggleText.textContent = "UNSOLVED";
    elements.statusToggleText.className = "toggle-label text-amber font-mono";
  }
}
// --- GRAPHICS CANVAS ENGINES ---
// Telemetry Oscilloscope Graph
let telemetryCanvasId = null;
let telemetryCurrentY = 0; // target flat line amplitude factor
function startTelemetryCanvas(complaint) {
  if (telemetryCanvasId) cancelAnimationFrame(telemetryCanvasId);
  const canvas = elements.telemetryCanvas;
  const ctx = canvas.getContext("2d");
  // Fix crisp high DPI resolution issues
  function resize() {
    canvas.width = canvas.parentElement.clientWidth * window.devicePixelRatio;
    canvas.height = canvas.parentElement.clientHeight * window.devicePixelRatio;
    ctx.scale(window.devicePixelRatio, window.devicePixelRatio);
  }
  resize();
  window.addEventListener("resize", resize);
  let time = 0;
  function draw() {
    const width = canvas.width / window.devicePixelRatio;
    const height = canvas.height / window.devicePixelRatio;
    
    ctx.clearRect(0, 0, width, height);
    // Dynamic wave parameters based on unsolved vs solved status
    const isSolved = complaint.status === "solved";
    
    // Smoothly transition the wave amplitude factor (to flatten when solved)
    const targetAmplitude = isSolved ? 0 : 35;
    telemetryCurrentY += (targetAmplitude - telemetryCurrentY) * 0.08;
    // Drawing the Waveform line
    ctx.beginPath();
    ctx.lineWidth = 2.5;
    
    // Glowing gradient line stroke
    const grad = ctx.createLinearGradient(0, 0, width, 0);
    if (isSolved) {
      grad.addColorStop(0, "rgba(16, 185, 129, 0.4)");
      grad.addColorStop(0.5, "rgba(16, 185, 129, 1)");
      grad.addColorStop(1, "rgba(16, 185, 129, 0.4)");
      ctx.strokeStyle = grad;
      ctx.shadowColor = "rgba(16, 185, 129, 0.5)";
    } else {
      grad.addColorStop(0, "rgba(0, 242, 254, 0.4)");
      grad.addColorStop(0.5, "rgba(245, 158, 11, 1)");
      grad.addColorStop(1, "rgba(0, 242, 254, 0.4)");
      ctx.strokeStyle = grad;
      ctx.shadowColor = "rgba(245, 158, 11, 0.5)";
    }
    
    ctx.shadowBlur = 8;
    const centerY = height / 2;
    for (let x = 0; x < width; x++) {
      // Composite oscillator equation
      let y = 0;
      
      if (telemetryCurrentY > 0.1) {
        // Combined Sine waves + random electrical jitter noise for raw telemetry feeling
        const wave1 = Math.sin(x * 0.02 + time * 0.08) * telemetryCurrentY;
        const wave2 = Math.sin(x * 0.04 - time * 0.12) * (telemetryCurrentY * 0.4);
        const noise = (Math.random() - 0.5) * 4; // micro noise spikes
        y = wave1 + wave2 + noise;
      } else {
        // Minor ambient vibration when stabilized
        y = Math.sin(x * 0.05 + time * 0.04) * 1.5;
      }
      
      if (x === 0) {
        ctx.moveTo(x, centerY + y);
      } else {
        ctx.lineTo(x, centerY + y);
      }
    }
    ctx.stroke();
    ctx.shadowBlur = 0; // reset shadow
    // Telemetry text overlay
    ctx.fillStyle = "rgba(0, 242, 254, 0.6)";
    ctx.font = "10px 'Share Tech Mono', monospace";
    ctx.fillText(`SWEEP_RATE: 280ms`, 15, 20);
    ctx.fillText(`VECTOR_LOCK: TRUE`, 15, 35);
    
    time++;
    telemetryCanvasId = requestAnimationFrame(draw);
  }
  draw();
}
function stopTelemetryCanvas() {
  if (telemetryCanvasId) {
    cancelAnimationFrame(telemetryCanvasId);
    telemetryCanvasId = null;
  }
}
// Background space particle and coordinates grid warp
function initBackgroundCanvas() {
  const canvas = elements.bgCanvas;
  const ctx = canvas.getContext("2d");
  let width = canvas.width = window.innerWidth;
  let height = canvas.height = window.innerHeight;
  window.addEventListener("resize", () => {
    width = canvas.width = window.innerWidth;
    height = canvas.height = window.innerHeight;
  });
  // Mouse coordinate tracker for gravity warp calculations
  const mouse = { x: null, y: null, targetX: null, targetY: null, radius: 180 };
  
  window.addEventListener("mousemove", (e) => {
    mouse.targetX = e.clientX;
    mouse.targetY = e.clientY;
  });
  window.addEventListener("mouseleave", () => {
    mouse.targetX = null;
    mouse.targetY = null;
  });
  // Create grid lines
  const gridSize = 80;
  function drawGrid() {
    ctx.strokeStyle = "rgba(0, 242, 254, 0.035)";
    ctx.lineWidth = 1;
    // Smooth ease mouse coordinates for soft gravity warping lag
    if (mouse.targetX !== null) {
      if (mouse.x === null) {
        mouse.x = mouse.targetX;
        mouse.y = mouse.targetY;
      } else {
        mouse.x += (mouse.targetX - mouse.x) * 0.08;
        mouse.y += (mouse.targetY - mouse.y) * 0.08;
      }
    } else {
      mouse.x = null;
      mouse.y = null;
    }
    // Horizontal Lines
    for (let y = 0; y < height; y += gridSize) {
      ctx.beginPath();
      for (let x = 0; x < width; x += 10) {
        let drawX = x;
        let drawY = y;
        // Apply warp gravity vector towards mouse
        if (mouse.x !== null) {
          const dx = x - mouse.x;
          const dy = y - mouse.y;
          const dist = Math.sqrt(dx * dx + dy * dy);
          
          if (dist < mouse.radius) {
            const force = (mouse.radius - dist) / mouse.radius;
            // Pull points slightly toward mouse
            drawX -= dx * force * 0.18;
            drawY -= dy * force * 0.18;
          }
        }
        if (x === 0) {
          ctx.moveTo(drawX, drawY);
        } else {
          ctx.lineTo(drawX, drawY);
        }
      }
      ctx.stroke();
    }
    // Vertical Lines
    for (let x = 0; x < width; x += gridSize) {
      ctx.beginPath();
      for (let y = 0; y < height; y += 10) {
        let drawX = x;
        let drawY = y;
        // Apply warp gravity vector towards mouse
        if (mouse.x !== null) {
          const dx = x - mouse.x;
          const dy = y - mouse.y;
          const dist = Math.sqrt(dx * dx + dy * dy);
          
          if (dist < mouse.radius) {
            const force = (mouse.radius - dist) / mouse.radius;
            drawX -= dx * force * 0.18;
            drawY -= dy * force * 0.18;
          }
        }
        if (y === 0) {
          ctx.moveTo(drawX, drawY);
        } else {
          ctx.lineTo(drawX, drawY);
        }
      }
      ctx.stroke();
    }
  }
  // Floating gravity dust particles list
  const particles = [];
  const particleCount = 45;
  for (let i = 0; i < particleCount; i++) {
    particles.push({
      x: Math.random() * width,
      y: Math.random() * height,
      vx: (Math.random() - 0.5) * 0.3,
      vy: (Math.random() - 0.5) * 0.3,
      radius: Math.random() * 2 + 1,
      alpha: Math.random() * 0.5 + 0.15
    });
  }
  function drawParticles() {
    particles.forEach(p => {
      // Standard particle drift motion
      p.x += p.vx;
      p.y += p.vy;
      // Warp vector under gravity influence towards mouse
      if (mouse.x !== null) {
        const dx = p.x - mouse.x;
        const dy = p.y - mouse.y;
        const dist = Math.sqrt(dx * dx + dy * dy);
        
        if (dist < mouse.radius) {
          const force = (mouse.radius - dist) / mouse.radius;
          // Drifts slightly towards the gravitational vacuum (mouse pointer)
          p.x -= dx * force * 0.02;
          p.y -= dy * force * 0.02;
        }
      }
      // Loop around screen boundaries
      if (p.x < 0) p.x = width;
      if (p.x > width) p.x = 0;
      if (p.y < 0) p.y = height;
      if (p.y > height) p.y = 0;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.radius, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(0, 242, 254, ${p.alpha})`;
      ctx.fill();
    });
  }
  // Tick loop
  function loop() {
    ctx.fillStyle = "rgba(4, 7, 16, 0.25)"; // slight fade trace for warps
    ctx.fillRect(0, 0, width, height);
    drawGrid();
    drawParticles();
    requestAnimationFrame(loop);
  }
  loop();
}