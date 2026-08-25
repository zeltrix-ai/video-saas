(() => {
  'use strict';

  const STORAGE_KEY = 'takeclipps-ui-state-v2';
  const defaultState = {
    projects: [
      { id: 1, name: 'Shopify tools breakdown', meta: '6 clips ready · 12:42 source', status: 'Ready', tone: '', progress: 100 },
      { id: 2, name: 'How I plan a product launch', meta: 'Analyzing audio events · 68%', status: 'Analyzing', tone: 'cyan', progress: 68 },
      { id: 3, name: 'Founder mistakes podcast', meta: 'Draft · edited 2h ago', status: 'Draft', tone: 'warm', progress: 35 }
    ],
    trainingConsent: false,
    reduceMotion: false,
    captionsDefaultOn: true,
    language: 'English',
    likedCandidates: [],
    activeProjectId: null,
    activeProjectName: null,
    activeVideoId: null,
    activeVideoName: null,
    activeJobId: null,
    activeJobVideoId: null,
    authenticatedUserId: null,
    preferences: [
      { icon: 'H', name: 'Hook reasoning', value: 'Proof + useful tension', confidence: 'High confidence' },
      { icon: '28', name: 'Clip duration', value: '22–35 seconds', confidence: 'Medium confidence' },
      { icon: 'B', name: 'Editing rhythm', value: 'Balanced, beat-aware', confidence: 'High confidence' },
      { icon: 'Aa', name: 'Caption style', value: 'Bold phrase groups', confidence: 'Medium confidence' }
    ]
  };

  let candidates = [
    { id: 1, score: 94, title: 'Three rules that change the math', duration: '0:28', hook: 'Thousands every month<br><em>starts with these 3 rules.</em>', summary: 'Clear promise, complete teaching payoff, and three natural visual chapters.', chips: ['Hook 96', 'Clarity 94', 'Payoff 92'], tone: '' },
    { id: 2, score: 89, title: 'The one-dollar validation test', duration: '0:21', hook: 'Before you spend big,<br><em>pass this $1 test.</em>', summary: 'Low-friction curiosity opening with a practical, standalone takeaway.', chips: ['Retention 91', 'Truth 96', 'Fit 88'], tone: 'alt' },
    { id: 3, score: 86, title: 'Your product is only half the equation', duration: '0:34', hook: 'A great product can still<br><em>lose every month.</em>', summary: 'Contrarian tension and strong context for a business education audience.', chips: ['Hook 90', 'Clarity 85', 'Visual 82'], tone: 'warm' },
    { id: 4, score: 82, title: 'Stop guessing your store economics', duration: '0:18', hook: 'This number decides<br><em>if your store survives.</em>', summary: 'Short, direct, and highly adaptable across Reels, TikTok, and Shorts.', chips: ['Fit 93', 'Payoff 80', 'Truth 91'], tone: 'alt' }
  ];

  const toolPanels = {
    captions: () => `
      <h2>Captions</h2><p>Review Whisper's wording before rendering. Low-confidence phrases are marked for attention.</p>
      ${activeEditDraft.source_text_detected ? '<div class="caption-source-notice">Text was detected in the source. Auto mode avoids adding a duplicate caption layer.</div>' : ''}
      <div class="caption-style-grid" role="group" aria-label="Caption style"><button class="caption-style is-active" type="button"><span>BOLD WORDS</span></button></div>
      <div class="control-stack"><label class="control-row"><span><strong>Source text handling</strong><small>Prevent duplicate captions automatically</small></span><select id="editor-source-text-policy"><option value="auto">Auto avoid duplicates</option><option value="always">Always add captions</option></select></label><label class="control-row"><span><strong>Placement</strong><small>Auto chooses the clearest safe band</small></span><select id="editor-caption-placement"><option value="auto">Auto</option><option value="top">Top</option><option value="bottom">Bottom</option></select></label><label class="control-row"><span><strong>Words per phrase</strong><small>Readable on a phone</small></span><select id="editor-caption-words"><option value="3">3 words</option><option value="4">4 words</option><option value="5">5 words</option></select></label><label class="switch-row"><span><strong>Burn captions into video</strong><small>Turn off to render without any added caption layer</small></span><input id="editor-captions-enabled" type="checkbox" ${activeEditDraft.captions_enabled ? 'checked' : ''}><i></i></label></div>
      <div class="caption-cue-list" aria-label="Editable caption phrases">${activeEditDraft.caption_cues.length ? activeEditDraft.caption_cues.map(cue => { const score = cue.confidence === null ? null : Number(cue.confidence); const label = score === null ? 'Review' : score < .7 ? 'Low confidence' : score < .85 ? 'Review' : 'High confidence'; return `<label class="caption-cue"><span>${secondsLabel(cue.start_ms)}–${secondsLabel(cue.end_ms)} <b class="caption-confidence ${score !== null && score < .7 ? 'is-low' : ''}">${label}</b></span><textarea class="editor-caption-cue" data-sequence-no="${cue.sequence_no}" rows="2">${escapeHTML(cue.text)}</textarea></label>`; }).join('') : '<p class="caption-empty">No transcript cues are available for this interval.</p>'}</div>`,
    hook: () => `
      <h2>Opening hook</h2><p>The hook represents the source result and uses the video's niche—not a copied template.</p>
      <label class="control-stack"><span class="sr-only">Hook text</span><textarea id="editor-hook-text" rows="5">${escapeHTML(activeEditDraft.hook_text || '')}</textarea></label>
      <div class="control-stack"><div class="control-row"><span><strong>Grounding</strong><small>Keep outcome claims truthful to the source</small></span><strong style="color:var(--accent)">Required</strong></div></div>`,
    audio: () => `
      <h2>Audio & beat sync</h2><p>Upload music once. Strong beats drive a bounded accent plan while speech stays protected.</p>
      <div class="control-stack"><label class="control-row"><span><strong>Upload music</strong><small>MP3, WAV, M4A, AAC, or OGG</small></span><input id="editor-music-file" type="file" accept="audio/*" style="max-width:145px"></label><label class="control-row"><span><strong>Music track</strong><small>${musicAssets.length ? 'Stored in this project' : 'No music uploaded'}</small></span><select id="editor-music-asset"><option value="">None</option>${musicAssets.map(asset => `<option value="${Number(asset.media_asset_id)}">${escapeHTML(asset.original_filename)}</option>`).join('')}</select></label><label><span class="eyebrow">Music mix · <b id="editor-mix-label">${Math.round(activeEditDraft.music_mix_percent)}%</b></span><input id="editor-music-mix" type="range" min="0" max="60" value="${activeEditDraft.music_mix_percent}" aria-label="Music mix"></label><label class="control-row"><span><strong>Beat-sync strength</strong><small>Maximum remains 3 accents per 10 seconds</small></span><select id="editor-beat-strength"><option value="subtle">Subtle</option><option value="balanced">Balanced</option><option value="high">High</option></select></label><label class="switch-row"><span><strong>Protect speech</strong><small>Side-chain ducking lowers music under voice</small></span><input id="editor-speech-ducking" type="checkbox" ${activeEditDraft.speech_ducking_enabled ? 'checked' : ''}><i></i></label></div>`,
    style: () => `
      <h2>Look & motion</h2><p>Visual energy supports the content instead of adding transitions everywhere.</p>
      <div class="control-stack"><label class="control-row"><span><strong>Start</strong><small>Seconds in source</small></span><input id="editor-start-seconds" type="number" min="0" step="0.1" value="${(activeEditDraft.start_ms / 1000).toFixed(1)}"></label><label class="control-row"><span><strong>End</strong><small>Seconds in source</small></span><input id="editor-end-seconds" type="number" min="0.1" step="0.1" value="${(activeEditDraft.end_ms / 1000).toFixed(1)}"></label><label class="control-row"><span><strong>Reframe</strong><small>Speaker-aware 9:16 crop</small></span><select id="editor-reframe-mode"><option value="auto">Auto</option><option value="speaker">Speaker</option><option value="face">Face</option><option value="manual">Manual</option></select></label></div>`,
    review: () => `
      <h2>Comments & review</h2><p>Leave time-linked notes for this project. Comments persist in MySQL.</p>
      <div class="control-stack">${reviewComments.length ? reviewComments.map(comment => `<div class="control-row"><span><strong>${escapeHTML(comment.display_name)}</strong><small>${comment.timeline_ms === null ? 'Project note' : `At ${secondsLabel(Number(comment.timeline_ms))}`} · ${escapeHTML(comment.body)}</small></span>${comment.resolved_at ? '<b>Resolved</b>' : ''}</div>`).join('') : '<p style="color:var(--muted)">No comments yet.</p>'}<label><span class="sr-only">New comment</span><textarea id="editor-comment" rows="3" placeholder="Add a review note at the current playhead"></textarea></label><button class="button button-primary button-wide" id="add-editor-comment" type="button">Add comment</button></div>`,
    history: () => `
      <h2>Edit history</h2><p>Committed versions are immutable. Undo and restore create another version.</p>
      <div class="edit-history-list">${editHistory.length ? editHistory.map(version => `<article class="edit-history-item ${version.is_current ? 'is-current' : ''}"><span><strong>Version ${Number(version.version_no)} · <i class="edit-history-source">${escapeHTML(version.source_kind)}</i></strong><small>${escapeHTML(version.change_summary || version.action_key)} · ${escapeHTML(version.display_name || version.request_source)}${version.qa_reference_count ? ` · ${Number(version.qa_reference_count)} QA refs` : ''}</small></span>${version.is_current && version.parent_edit_version_id ? `<button class="text-button undo-edit-version" type="button" data-target-version-id="${Number(version.parent_edit_version_id)}">Undo</button>` : !version.is_current ? `<button class="text-button restore-edit-version" type="button" data-target-version-id="${Number(version.edit_version_id)}">Restore</button>` : '<b>Current</b>'}</article>`).join('') : '<p style="color:var(--muted)">No committed versions yet.</p>'}</div>`,
    plan: () => `
      <h2>AI edit plan</h2><p>Inspect exactly what will change and what stays protected before an application-owned tool runs.</p>
      ${activeEditPlan ? `<div class="plan-preview"><p class="eyebrow">${escapeHTML(activeEditPlan.status)}</p><h3>${escapeHTML(activeEditPlan.reason)}</h3><ul>${activeEditPlan.preview.changes.map(change => `<li><strong>${escapeHTML(change.action_type.replaceAll('_',' '))}</strong><small>${escapeHTML(change.affected_properties.join(', '))}</small></li>`).join('')}</ul><p><strong>Preserved:</strong> ${escapeHTML((activeEditPlan.preview.preserved_properties || []).join(', ') || 'No unchanged group was asserted')}</p><p><strong>Assumptions:</strong> ${escapeHTML((activeEditPlan.preview.assumptions || []).join(' · ') || 'None')}</p><div class="monitoring-actions">${activeEditPlan.status === 'awaiting_confirmation' ? '<button class="button button-secondary" id="confirm-edit-plan" type="button">Confirm plan</button>' : ''}<button class="button button-primary" id="apply-edit-plan" type="button" ${activeEditPlan.status === 'awaiting_confirmation' ? 'disabled' : ''}>Apply safe plan</button></div></div>` : '<button class="button button-primary button-wide" id="preview-edit-plan" type="button">Preview current draft as a plan</button>'}`
  };

  let state = loadState();
  let toastTimer;
  let selectedVideoValid = false;
  let currentProjectId = state.activeProjectId ? Number(state.activeProjectId) : null;
  let currentJobId = state.activeJobId ? Number(state.activeJobId) : null;
  let currentProjectName = state.activeProjectName || 'Your video';
  let currentVideoId = state.activeVideoId ? Number(state.activeVideoId) : null;
  let currentVideoName = state.activeVideoName || 'Selected video';
  let currentJobVideoId = state.activeJobVideoId ? Number(state.activeJobVideoId) : null;
  let projectVideos = [];
  let projectRevision = 0;
  let projectSettings = null;
  let guidelineCenter = { versions: [], current_guideline_version_id: null, can_manage: false };
  let campaignRuleCenter = { batches: [], versions: [], can_manage: false, enforceable_rule_count: 0, active_campaign_rule_version_id: null, active_revision: 0 };
  let campaignConflictCenter = { scans: [], resolutions: [], compliance_results: [], can_manage: false, policy_version: 'campaign-rule-scope-precedence.d022.v1' };
  let guidelineRefreshTimer = null;
  let campaignRuleRefreshTimer = null;
  let selectedBatchVideoIds = new Set();
  let pendingUploadRequestId = null;
  let addToProjectId = null;
  let pendingArchiveVideoId = null;
  let activeMode = 'simple';
  let csrfToken = '';
  let currentWorkspaceId = 1;
  let activeCandidateId = null;
  let musicAssets = [];
  let reviewComments = [];
  let editHistory = [];
  let monitoringDashboard = null;
  let activeEditVersionId = null;
  let activeEditPlan = null;
  let activeCommittedState = null;
  let editorDraftTimer = null;
  let authMode = 'login';
  let activeEditDraft = { start_ms: 0, end_ms: 15000, hook_text: '', captions_enabled: true, caption_words_per_phrase: 4, caption_placement: 'auto', source_text_policy: 'auto', source_text_detected: false, caption_cues: [], caption_overrides: [], reframe_mode: 'auto', music_asset_id: null, music_mix_percent: 20, speech_ducking_enabled: true, beat_sync_strength: 'balanced' };

  function loadState() {
    try {
      const saved = JSON.parse(localStorage.getItem(STORAGE_KEY));
      return { ...defaultState, ...saved };
    } catch (_) {
      return structuredClone(defaultState);
    }
  }

  function saveState() {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  }

  function prepareJSONDownload(link, filename, payload) {
    const blob = new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    link.href = url;
    link.download = filename;
    setTimeout(() => URL.revokeObjectURL(url), 10000);
  }

  function escapeHTML(value) {
    return String(value).replace(/[&<>'"]/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#39;', '"': '&quot;' }[char]));
  }

  function showToast(message) {
    const toast = document.querySelector('.toast');
    toast.textContent = message;
    toast.classList.add('is-visible');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove('is-visible'), 2800);
  }

  function navigate(route, updateHash = true) {
    const validRoute = document.querySelector(`[data-view="${CSS.escape(route)}"]`) ? route : 'home';
    document.querySelectorAll('.view').forEach(view => view.classList.toggle('is-active', view.dataset.view === validRoute));
    document.querySelectorAll('.nav-item[data-route], .bottom-nav [data-route]').forEach(item => {
      const active = item.dataset.route === validRoute || (['processing', 'results', 'editor'].includes(validRoute) && item.dataset.route === 'projects');
      item.classList.toggle('is-active', active);
      if (active) item.setAttribute('aria-current', 'page'); else item.removeAttribute('aria-current');
    });
    if (updateHash) history.replaceState(null, '', `#${validRoute}`);
    window.scrollTo({ top: 0, behavior: state.reduceMotion ? 'auto' : 'smooth' });
    document.title = `${validRoute[0].toUpperCase()}${validRoute.slice(1)} — takeclipps`;
    if (validRoute === 'monitoring' && csrfToken) loadMonitoring().catch(error => {
      document.querySelector('#monitoring-dashboard').innerHTML = `<section class="monitoring-card monitoring-error"><h2>Monitoring unavailable</h2><p>${escapeHTML(error.message)}</p></section>`;
    });
  }

  function renderMonitoring() {
    const root = document.querySelector('#monitoring-dashboard');
    if (!root || !monitoringDashboard) return;
    const pointer = monitoringDashboard.pointer;
    const slots = Object.entries(pointer.manifest || {}).map(([slot, entry]) => `<li><strong>${escapeHTML(slot.replaceAll('_', ' '))}</strong><span class="source-badge ${entry.availability === 'recorded' ? 'is-overridden' : ''}">${escapeHTML(entry.availability)}</span><small>${entry.availability === 'recorded' ? `${entry.components.length} exact version${entry.components.length === 1 ? '' : 's'}` : escapeHTML(entry.reason)}</small></li>`).join('');
    const alerts = monitoringDashboard.alerts.length ? monitoringDashboard.alerts.map(alert => `<article class="monitoring-row"><span><strong>${escapeHTML(alert.rule_key)} · ${escapeHTML(alert.classification)}</strong><small>${Number(alert.failure_count)}/${Number(alert.event_count)} failures across ${Number(alert.distinct_input_count)} inputs</small></span><b class="source-badge ${alert.classification === 'systemic' ? 'monitoring-danger' : ''}">${escapeHTML(alert.status)}</b></article>`).join('') : '<p class="monitoring-empty">No evaluated alerts yet.</p>';
    const audit = monitoringDashboard.audit.map(event => `<article class="monitoring-row"><span><strong>${escapeHTML(event.action_key)} · pointer ${Number(event.pointer_lock_version)}</strong><small>${escapeHTML(event.reason)} · ${escapeHTML(event.display_name)}</small></span><time>${escapeHTML(event.created_at)}</time></article>`).join('');
    root.innerHTML = `<section class="monitoring-card monitoring-release"><div class="settings-section-head"><div><p class="eyebrow">Authoritative release pointer</p><h2>${escapeHTML(pointer.version_label)}</h2><p>Manifest ${escapeHTML(pointer.manifest_checksum.slice(0, 16))}…</p></div><span class="status-pill monitoring-state-${escapeHTML(pointer.state)}"><i></i>${escapeHTML(pointer.state)}</span></div><ul class="lineage-slot-list">${slots}</ul><div class="monitoring-actions"><button class="button button-secondary" type="button" data-release-action="${pointer.state === 'paused' ? 'recover' : 'pause'}">${pointer.state === 'paused' ? 'Recover new work' : 'Pause new work'}</button><button class="button button-danger" type="button" data-release-action="rollback" ${pointer.rollback_release_bundle_id ? '' : 'disabled'}>Rollback release</button></div><p class="monitoring-constraint">${escapeHTML(monitoringDashboard.reproducibility.constraint)}</p></section><section class="monitoring-card"><p class="eyebrow">Measured alerts</p><h2>Incident classification</h2>${alerts}</section><section class="monitoring-card"><p class="eyebrow">Immutable audit trail</p><h2>Release operations</h2>${audit || '<p class="monitoring-empty">No release operations recorded.</p>'}</section>`;
  }

  async function loadMonitoring() {
    monitoringDashboard = await api(`monitoring.php?workspace_id=${encodeURIComponent(currentWorkspaceId)}`);
    renderMonitoring();
  }

  async function changeRelease(action) {
    if (!monitoringDashboard) return;
    const reason = action === 'rollback' ? 'Operator rollback from monitoring console' : action === 'pause' ? 'Operator paused new work during investigation' : 'Operator recovered new work after investigation';
    await api('monitoring.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action, workspace_id: currentWorkspaceId, expected_lock_version: Number(monitoringDashboard.pointer.lock_version), request_id: crypto.randomUUID(), reason }) });
    await loadMonitoring(); showToast(`Release ${action} recorded in the immutable audit trail.`);
  }

  function projectThumb(project) {
    return `<span class="project-thumb ${escapeHTML(project.tone || '')}" aria-hidden="true"></span>`;
  }

  function renderProjects() {
    const continueGrid = document.querySelector('#continue-grid');
    continueGrid.innerHTML = state.projects.slice(0, 3).map(project => `
      <button class="continue-card" type="button" data-open-project="${project.id}">
        ${projectThumb(project)}
        <span class="continue-copy"><strong>${escapeHTML(project.name)}</strong><span>${escapeHTML(project.meta)}</span><span class="mini-progress"><i style="width:${project.progress}%"></i></span></span>
        <svg aria-hidden="true"><use href="assets/icons.svg#arrow"></use></svg>
      </button>`).join('');

    const projectList = document.querySelector('#project-list');
    projectList.innerHTML = state.projects.map(project => `
      <button class="project-row" type="button" data-open-project="${project.id}" data-project-name="${escapeHTML(project.name.toLowerCase())}" data-project-status="${escapeHTML(project.status.toLowerCase())}">
        ${projectThumb(project)}
        <span class="project-meta"><strong>${escapeHTML(project.name)}</strong><span>${escapeHTML(project.meta)}</span></span>
        <span class="project-status ${project.status === 'Ready' ? 'ready' : ''}">${escapeHTML(project.status)}</span>
      </button>`).join('');
    applyProjectFilters();
  }

  function persistActiveContext() {
    state.activeProjectId = currentProjectId;
    state.activeProjectName = currentProjectName;
    state.activeVideoId = currentVideoId;
    state.activeVideoName = currentVideoName;
    saveState();
  }

  function resetAccountContext(authenticatedUserId = null) {
    state.authenticatedUserId = authenticatedUserId;
    state.projects = [];
    state.likedCandidates = [];
    state.activeProjectId = null;
    state.activeProjectName = null;
    state.activeVideoId = null;
    state.activeVideoName = null;
    state.activeJobId = null;
    state.activeJobVideoId = null;
    currentProjectId = null;
    currentProjectName = 'Your video';
    currentVideoId = null;
    currentVideoName = 'Selected video';
    currentJobId = null;
    currentJobVideoId = null;
    projectVideos = [];
    projectRevision = 0;
    projectSettings = null;
    guidelineCenter = { versions: [], current_guideline_version_id: null, can_manage: false };
    campaignRuleCenter = { batches: [], versions: [], can_manage: false, enforceable_rule_count: 0, active_campaign_rule_version_id: null, active_revision: 0 };
    campaignConflictCenter = { scans: [], resolutions: [], compliance_results: [], can_manage: false, policy_version: 'campaign-rule-scope-precedence.d022.v1' };
    clearTimeout(guidelineRefreshTimer);
    clearTimeout(campaignRuleRefreshTimer);
    selectedBatchVideoIds.clear();
    saveState();
    renderProjects();
    renderProjectVideos();
    renderGuidelines();
  }

  function resetVideoUploadForm() {
    const fileInput = document.querySelector('#video-file');
    const clipCount = document.querySelector('#clip-count');
    selectedVideoValid = false;
    pendingUploadRequestId = null;
    fileInput.value = '';
    clipCount.value = '3';
    document.querySelector('#upload-title').textContent = 'Choose a video';
    document.querySelector('#upload-help').textContent = 'MP4, MOV, WEBM · up to 4 hours';
    document.querySelector('#clip-count-warning').hidden = true;
  }

  function renderProjectVideos() {
    const manager = document.querySelector('#project-video-manager');
    manager.hidden = !currentProjectId;
    if (!currentProjectId) return;
    document.querySelector('#project-video-title').textContent = currentProjectName;
    const list = document.querySelector('#project-video-list');
    if (!projectVideos.length) {
      list.innerHTML = '<p class="video-card-meta">No active videos. Add a source to continue.</p>';
      document.querySelector('#batch-generate-videos').disabled = true;
      renderSelectedVideoSettings();
      return;
    }
    selectedBatchVideoIds = new Set([...selectedBatchVideoIds].filter(id => projectVideos.some(video => Number(video.video_id) === Number(id))));
    list.innerHTML = projectVideos.map((video, index) => {
      const selected = Number(video.video_id) === Number(currentVideoId);
      const countValue = video.clip_count_mode === 'ai' ? 'ai' : String(video.requested_clip_count);
      const countLabel = video.clip_count_mode === 'ai' ? 'AI decides' : `Up to ${video.requested_clip_count}`;
      const duration = video.duration_ms ? secondsLabel(Number(video.duration_ms)) : 'Duration unavailable';
      return `<article class="project-video-card ${selected ? 'is-selected' : ''}" data-video-card="${video.video_id}">
        <div class="video-card-main"><div><input class="video-name-input" data-video-name="${video.video_id}" value="${escapeHTML(video.name)}" maxlength="160" aria-label="Video name"><p class="video-card-meta">Video ID ${video.video_id} · ${duration} · ${escapeHTML(countLabel)} · ${escapeHTML(video.status)}</p><label class="video-card-meta">Clip ceiling <select data-video-count="${video.video_id}"><option value="1" ${countValue === '1' ? 'selected' : ''}>1 clip</option><option value="3" ${countValue === '3' ? 'selected' : ''}>Up to 3 — recommended</option><option value="5" ${countValue === '5' ? 'selected' : ''}>Up to 5</option><option value="ai" ${countValue === 'ai' ? 'selected' : ''}>AI decides</option></select></label>${['5','ai'].includes(countValue) ? '<small class="quality-warning" data-managed-quality-warning="true">We may return fewer clips when weaker distinct moments do not pass the quality gates.</small>' : ''}</div><span class="project-status ${video.status === 'ready' ? 'ready' : ''}">${escapeHTML(video.latest_job_status || video.status)}</span></div>
        <div class="video-card-actions"><label class="batch-select"><input type="checkbox" data-batch-video="${video.video_id}" ${selectedBatchVideoIds.has(Number(video.video_id)) ? 'checked' : ''}>Batch</label><button class="button ${selected ? 'button-primary' : 'button-secondary'}" type="button" data-select-video="${video.video_id}">${selected ? 'Selected' : 'Open video'}</button><button class="button button-secondary" type="button" data-save-video-count="${video.video_id}">Save clip limit</button><button class="button button-secondary" type="button" data-rename-video="${video.video_id}">Save name</button><button class="button button-secondary" type="button" data-move-video="${video.video_id}" data-direction="-1" ${index === 0 ? 'disabled' : ''}>Move up</button><button class="button button-secondary" type="button" data-move-video="${video.video_id}" data-direction="1" ${index === projectVideos.length - 1 ? 'disabled' : ''}>Move down</button><button class="button button-secondary" type="button" data-archive-video="${video.video_id}">Remove</button></div>
      </article>`;
    }).join('');
    document.querySelector('#batch-generate-videos').disabled = selectedBatchVideoIds.size === 0;
    renderSelectedVideoSettings();
  }

  function renderGuidelines() {
    const container = document.querySelector('#guideline-version-list');
    const badge = document.querySelector('#guideline-current-badge');
    const uploadForm = document.querySelector('#guideline-upload-form');
    const pasteForm = document.querySelector('#guideline-paste-form');
    if (!container || !badge) return;
    uploadForm.querySelectorAll('input,button').forEach(control => { control.disabled = !guidelineCenter.can_manage; });
    pasteForm.querySelectorAll('textarea,button').forEach(control => { control.disabled = !guidelineCenter.can_manage; });
    const current = guidelineCenter.versions.find(version => Number(version.guideline_version_id) === Number(guidelineCenter.current_guideline_version_id));
    badge.textContent = current ? `Current source · v${current.version_no}` : 'No current source';
    if (!guidelineCenter.versions.length) {
      container.innerHTML = `<p class="video-card-meta">No guideline versions yet.${guidelineCenter.can_manage ? ' Upload a file or paste text to begin.' : ''} No AI rules are extracted, confirmed, or enforced.</p>`;
      return;
    }
    container.innerHTML = guidelineCenter.versions.map(version => {
      const id = Number(version.guideline_version_id);
      const status = String(version.status || 'queued');
      const selectable = ['draft','current'].includes(status) && guidelineCenter.can_manage;
      const preview = version.extracted_text ? `<details><summary>View deterministically extracted text</summary><pre>${escapeHTML(version.extracted_text)}</pre></details>` : '';
      const error = version.error_message ? `<p class="guideline-error">${escapeHTML(version.error_message)}</p>` : '';
      const download = version.source_kind === 'file' ? `<a class="button button-secondary" href="api/guidelines.php?project_id=${encodeURIComponent(currentProjectId)}&download=${id}">Download original</a>` : '';
      const extractable = selectable && Boolean(version.extracted_sha256);
      return `<article class="guideline-version-card ${status === 'current' ? 'is-current' : ''}" data-guideline-version="${id}"><div class="guideline-version-head"><div><p class="eyebrow">Version ${Number(version.version_no)}</p><h4>${escapeHTML(version.original_filename)}</h4><p>${escapeHTML(version.document_type.toUpperCase())} · ${Number(version.byte_size).toLocaleString()} bytes · uploaded by ${escapeHTML(version.uploader_name || `User ${version.uploaded_by_user_id}`)}</p></div><span class="source-badge ${status === 'current' ? 'is-overridden' : ''}">${escapeHTML(status)}</span></div><p class="guideline-checksum">Source SHA-256 <code>${escapeHTML(version.source_sha256)}</code>${version.extracted_sha256 ? `<br>Text SHA-256 <code>${escapeHTML(version.extracted_sha256)}</code>` : ''}</p>${error}${preview}<div class="video-card-actions">${download}<button class="button button-primary" type="button" data-select-guideline="${id}" ${selectable && status !== 'current' ? '' : 'disabled'}>${status === 'current' ? 'Current source' : 'Make current source'}</button><button class="button button-secondary" type="button" data-extract-guideline-rules="${id}" ${extractable ? '' : 'disabled'}>Extract proposed rules</button></div></article>`;
    }).join('');
  }

  function renderCampaignRules() {
    const container = document.querySelector('#campaign-rule-batches');
    const versions = document.querySelector('#campaign-rule-version-history');
    const activeBadge = document.querySelector('#campaign-rule-active-badge');
    if (!container) return;
    if (activeBadge) activeBadge.textContent = campaignRuleCenter.active_campaign_rule_version_id ? `Active · v${campaignRuleCenter.versions?.find(version => Number(version.campaign_rule_version_id) === Number(campaignRuleCenter.active_campaign_rule_version_id))?.version_no || campaignRuleCenter.active_campaign_rule_version_id} · ${Number(campaignRuleCenter.enforceable_rule_count)} rules` : 'No active rules';
    if (!campaignRuleCenter.batches?.length) container.innerHTML = '<p class="video-card-meta">No proposal batches yet. Choose a readable guideline version and extract proposed rules.</p>';
    else container.innerHTML = campaignRuleCenter.batches.map(batch => {
      const status = String(batch.job_status || batch.status);
      const proposals = batch.proposals || [];
      const rules = proposals.length ? proposals.map(rule => {
        const review = rule.review || {};
        const decision = String(review.decision || '');
        const category = review.final_category || rule.category;
        const wording = review.final_wording || rule.normalized_wording;
        const scope = review.final_applicability_scope || rule.applicability_scope;
        const disposition = review.uncertainty_disposition || (rule.material_uncertainty ? 'unresolved' : 'not_applicable');
        const labels = [rule.uncertainty !== 'clear' ? rule.uncertainty : '', rule.conflict_group ? 'conflict' : '', rule.is_inferred ? 'inferred' : ''].filter(Boolean);
        const location = rule.page_number ? `Page ${rule.page_number}` : `Text anchor ${rule.anchor_ordinal} · chars ${rule.char_start}–${rule.char_end}`;
        const options = ['Mandatory','Preferred','Avoid','Prohibited'].map(value => `<option ${value === category ? 'selected' : ''}>${value}</option>`).join('');
        const scopes = ['all_clips','opening','captions','audio','visual','platform','custom'].map(value => `<option value="${value}" ${value === scope ? 'selected' : ''}>${value.replaceAll('_',' ')}</option>`).join('');
        const decisionOptions = [['','Choose review state'],['accepted','Accept proposal'],['edited','Accept with edits'],['rejected','Reject proposal']].map(([value,label]) => `<option value="${value}" ${value === decision ? 'selected' : ''}>${label}</option>`).join('');
        const uncertainty = rule.material_uncertainty ? `<label><span>Material uncertainty</span><select data-rule-disposition ${campaignRuleCenter.can_manage ? '' : 'disabled'}><option value="unresolved" ${disposition === 'unresolved' ? 'selected' : ''}>Needs clarification</option><option value="explicitly_accepted" ${disposition === 'explicitly_accepted' ? 'selected' : ''}>Explicitly accept uncertainty</option><option value="resolved" ${disposition === 'resolved' ? 'selected' : ''}>Resolved by my edit</option></select></label>` : '<input data-rule-disposition type="hidden" value="not_applicable">';
        return `<article class="campaign-rule-card campaign-rule-review" data-rule-proposal="${Number(rule.campaign_rule_proposal_id)}" data-rule-batch-id="${Number(batch.campaign_rule_extraction_batch_id)}"><div class="guideline-version-head"><div><p class="eyebrow">${escapeHTML(rule.category)} · ${escapeHTML(rule.applicability_scope.replaceAll('_',' '))}</p><h4>${escapeHTML(rule.normalized_wording)}</h4></div><span class="source-badge rule-review-state">${escapeHTML(rule.review_state || 'Proposed')}</span></div><p class="rule-evidence-location">${escapeHTML(location)} · evidence ${escapeHTML(rule.anchor_sha256.slice(0, 12))}…</p>${rule.supporting_quote ? `<blockquote>${escapeHTML(rule.supporting_quote)}</blockquote>` : '<p class="rule-inferred">Inferred interpretation — no direct supporting quote claimed.</p>'}<div class="rule-labels">${labels.map(label => `<span>${escapeHTML(label)}</span>`).join('') || '<span>direct evidence</span>'}</div><div class="rule-review-controls"><label><span>Decision</span><select data-rule-decision ${campaignRuleCenter.can_manage ? '' : 'disabled'}>${decisionOptions}</select></label><label><span>Final category</span><select data-rule-category ${campaignRuleCenter.can_manage ? '' : 'disabled'}>${options}</select></label><label class="rule-wording"><span>Final wording</span><textarea data-rule-wording rows="2" maxlength="500" ${campaignRuleCenter.can_manage ? '' : 'disabled'}>${escapeHTML(wording)}</textarea></label><label><span>Applicability</span><select data-rule-scope ${campaignRuleCenter.can_manage ? '' : 'disabled'}>${scopes}</select></label>${uncertainty}<button class="button button-secondary" data-save-rule-review type="button" ${campaignRuleCenter.can_manage ? '' : 'disabled'}>Save review</button></div></article>`;
      }).join('') : `<p class="video-card-meta">${status === 'succeeded' ? 'No supported proposals were found.' : 'No proposals are stored unless validation succeeds.'}</p>`;
      const actions = batch.available_actions || {};
      const confirmation = status === 'succeeded' && proposals.length && campaignRuleCenter.can_manage ? `<button class="button button-primary" data-confirm-rule-batch="${Number(batch.campaign_rule_extraction_batch_id)}" type="button">Confirm final rule version</button>` : '';
      return `<article class="campaign-rule-batch" data-rule-batch="${Number(batch.campaign_rule_extraction_batch_id)}"><div class="settings-section-head"><div><p class="eyebrow">Proposal batch v${Number(batch.proposal_version_no)} · guideline ${Number(batch.guideline_version_id)}</p><h4>${escapeHTML(status.replaceAll('_',' '))}</h4><p>Stage ${escapeHTML(batch.stage_key)} · ${Math.round(Number(batch.progress_percent))}% · model ${escapeHTML(batch.model_name)} · immutable release ${Number(batch.release_snapshot_id)}</p></div><span class="source-badge">${campaignRuleCenter.active_campaign_rule_version_id ? 'Review for next version' : 'Not active'}</span></div>${batch.job_error_message ? `<p class="guideline-error">${escapeHTML(batch.job_error_message)}</p>` : ''}<div class="video-card-actions">${actions.cancel ? `<button class="button button-secondary" data-rule-job-action="cancel" data-job-id="${Number(batch.processing_job_id)}" type="button">Cancel safely</button>` : ''}${actions.retry ? `<button class="button button-secondary" data-rule-job-action="retry" data-job-id="${Number(batch.processing_job_id)}" type="button">Retry safely</button>` : ''}${confirmation}</div><div class="campaign-rule-grid">${rules}</div><p class="rule-boundary">Proposals remain immutable and non-enforceable until an authorized user confirms this complete review. Rejected proposals remain visible in history.</p></article>`;
    }).join('');
    if (versions) versions.innerHTML = campaignRuleCenter.versions?.length ? `<div class="settings-section-head"><div><p class="eyebrow">Immutable confirmation history</p><h4>Confirmed versions</h4></div></div>${campaignRuleCenter.versions.map(version => `<article class="campaign-rule-version ${version.is_active ? 'is-active' : ''}"><div><strong>Version ${Number(version.version_no)}</strong><span class="source-badge">${version.is_active ? 'Active' : 'Confirmed'}</span><p>Confirmed by ${escapeHTML(version.confirmer_name)} (${escapeHTML(version.confirmer_role_key)}) · guideline ${Number(version.guideline_version_id)} · proposal batch ${Number(version.campaign_rule_extraction_batch_id)}</p><p>${Number(version.accepted_count)} accepted · ${Number(version.edited_count)} edited · ${Number(version.rejected_count)} rejected · ${Number(version.enforceable_count)} enforceable</p></div></article>`).join('')}` : '<p class="video-card-meta">No confirmed versions yet.</p>';
  }

  async function loadCampaignRules(projectId) {
    campaignRuleCenter = await api(`campaign-rule-confirmations.php?project_id=${encodeURIComponent(projectId)}`);
    renderCampaignRules();
    campaignConflictCenter = await api(`campaign-rule-conflicts.php?project_id=${encodeURIComponent(projectId)}`);
    renderCampaignConflicts(); clearTimeout(campaignRuleRefreshTimer);
    if (campaignRuleCenter.batches.some(batch => ['queued','running'].includes(String(batch.job_status)))) {
      campaignRuleRefreshTimer = setTimeout(() => { if (Number(currentProjectId) === Number(projectId)) loadCampaignRules(projectId).catch(error => showToast(error.message)); }, 1200);
    }
    return campaignRuleCenter;
  }

  function renderCampaignConflicts() {
    const select = document.querySelector('#conflict-version-select');
    const list = document.querySelector('#campaign-conflict-list');
    const history = document.querySelector('#campaign-conflict-history');
    const badge = document.querySelector('#campaign-conflict-badge');
    const form = document.querySelector('#campaign-conflict-resolution');
    if (!select || !list || !history) return;
    const selected = Number(select.value || campaignRuleCenter.versions?.[0]?.campaign_rule_version_id || 0);
    select.innerHTML = (campaignRuleCenter.versions || []).map(version => `<option value="${Number(version.campaign_rule_version_id)}" ${Number(version.campaign_rule_version_id) === selected ? 'selected' : ''}>Version ${Number(version.version_no)} · ${version.is_active ? 'Active version' : 'Historical version'}</option>`).join('') || '<option value="">No confirmed version</option>';
    const scan = (campaignConflictCenter.scans || []).find(item => Number(item.campaign_rule_version_id) === Number(select.value)) || campaignConflictCenter.scans?.[0];
    badge.textContent = scan ? `${Number(scan.blocking_count)} blocking · ${Number(scan.advisory_count)} advisory` : 'No conflict scan';
    if (!scan) { list.innerHTML = '<p class="video-card-meta">Choose a confirmed version and run a deterministic scan.</p>'; form.hidden = true; }
    else {
      list.innerHTML = scan.conflicts.length ? scan.conflicts.map(conflict => {
        const blocking = conflict.severity === 'blocking';
        const status = blocking ? 'Blocking conflict · Unresolved' : conflict.resolution_state === 'policy_resolved' ? 'Advisory conflict · D022 policy resolved' : 'Advisory conflict';
        const choice = blocking && campaignConflictCenter.can_manage ? `<label class="conflict-decision"><span>Your resolution</span><select data-conflict-decision data-conflict-id="${Number(conflict.campaign_rule_conflict_id)}"><option value="">Choose a user decision</option><option value="choose_left">Keep left · supersede right</option><option value="choose_right">Keep right · supersede left</option><option value="reject_left">Reject left</option><option value="reject_right">Reject right</option><option value="edit_left">Edit and keep left</option><option value="edit_right">Edit and keep right</option></select><input data-conflict-edit placeholder="Edited rule wording (only for Edit)" maxlength="500"></label>` : '';
        return `<article class="campaign-conflict-card ${blocking ? 'is-blocking' : 'is-advisory'}" data-conflict-card="${Number(conflict.campaign_rule_conflict_id)}"><div class="guideline-version-head"><div><p class="eyebrow">Conflict detected · ${escapeHTML(conflict.conflict_type.replaceAll('_',' '))}</p><h4>${escapeHTML(conflict.governed_subject)}</h4></div><span class="source-badge">${escapeHTML(status)}</span></div><div class="conflict-rules"><div class="conflict-rule"><strong>Left · ${escapeHTML(conflict.left_category)}</strong><small>${escapeHTML(conflict.left_scope_level)}${conflict.left_scope_target ? ` · ${escapeHTML(conflict.left_scope_target)}` : ''}</small>${escapeHTML(conflict.left_wording)}</div><div class="conflict-rule"><strong>Right · ${escapeHTML(conflict.right_category)}</strong><small>${escapeHTML(conflict.right_scope_level)}${conflict.right_scope_target ? ` · ${escapeHTML(conflict.right_scope_target)}` : ''}</small>${escapeHTML(conflict.right_wording)}</div></div>${choice}</article>`;
      }).join('') : '<p class="video-card-meta">No conflicts detected. This immutable scan remains in history.</p>';
      form.hidden = !campaignConflictCenter.can_manage || Number(scan.blocking_count) === 0;
      form.dataset.scanId = Number(scan.campaign_rule_conflict_scan_id);
      form.dataset.parentVersionId = Number(scan.campaign_rule_version_id);
    }
    const resolutions = (campaignConflictCenter.resolutions || []).map(item => `<article><strong>User resolved · Version ${Number(item.child_version_no)}</strong><p>Historical version ${Number(item.parent_version_no)} → ${item.child_campaign_rule_version_id === campaignRuleCenter.active_campaign_rule_version_id ? 'Active version' : 'Historical version'} · ${escapeHTML(item.resolver_name)} · ${escapeHTML(item.reason)}</p></article>`).join('');
    const compliance = (campaignConflictCenter.compliance_results || []).map(item => `<article><strong>${item.status === 'needs_review' ? 'Revalidation pending' : 'Revalidation completed'}</strong><p>Rule version ${Number(item.campaign_rule_version_id)} · original governing version ${item.original_campaign_rule_version_id || 'none'} · result ${Number(item.campaign_rule_compliance_result_id)}</p></article>`).join('');
    history.innerHTML = resolutions + compliance || '<p class="video-card-meta">No user resolutions or explicit revalidation results yet.</p>';
  }

  async function scanSelectedRuleVersion() {
    const versionId = Number(document.querySelector('#conflict-version-select').value);
    if (!versionId) { showToast('Choose a confirmed version first.'); return; }
    await api('campaign-rule-conflicts.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'scan', project_id: currentProjectId, campaign_rule_version_id: versionId, target_context: {}, request_id: crypto.randomUUID() }) });
    await loadCampaignRules(currentProjectId); showToast('Deterministic D022 conflict scan stored immutably.');
  }

  async function loadGuidelines(projectId) {
    guidelineCenter = await api(`guidelines.php?project_id=${encodeURIComponent(projectId)}`);
    renderGuidelines();
    await loadCampaignRules(projectId);
    clearTimeout(guidelineRefreshTimer);
    if (guidelineCenter.versions.some(version => ['queued','processing'].includes(version.status))) {
      guidelineRefreshTimer = setTimeout(() => {
        if (Number(currentProjectId) === Number(projectId)) loadGuidelines(projectId).catch(error => showToast(error.message));
      }, 1200);
    }
    return guidelineCenter;
  }

  function renderProjectDefaults() {
    const defaults = projectSettings?.defaults;
    if (!defaults) return;
    document.querySelector('#project-defaults-revision').textContent = `Revision ${defaults.revision}`;
    document.querySelector('#default-target-platform').value = defaults.target_platform;
    document.querySelector('#default-objective').value = defaults.objective;
    document.querySelector('#default-min-duration').value = Math.round(Number(defaults.min_duration_ms) / 1000);
    document.querySelector('#default-max-duration').value = Math.round(Number(defaults.max_duration_ms) / 1000);
    document.querySelector('#default-edit-intensity').value = defaults.edit_intensity;
  }

  function renderSelectedVideoSettings() {
    const container = document.querySelector('#selected-video-settings');
    if (!currentVideoId || !projectSettings?.settings || Number(projectSettings.video_id) !== Number(currentVideoId)) {
      container.innerHTML = '<p class="video-card-meta">Select or add a video to inspect inherited settings and overrides.</p>';
      return;
    }
    const labels = { target_platform: 'Platform', objective: 'Goal', min_duration_ms: 'Minimum duration (ms)', max_duration_ms: 'Maximum duration (ms)', edit_intensity: 'Editing energy' };
    const rows = Object.entries(projectSettings.settings).map(([key, setting]) => {
      const source = setting.source === 'overridden' ? 'Overridden' : 'Inherited';
      return `<div class="video-setting-row"><label><span>${labels[key]} <b class="source-badge ${setting.source === 'overridden' ? 'is-overridden' : ''}" data-setting-source="${key}">${source}</b></span><input data-setting-value="${key}" value="${escapeHTML(setting.value)}" aria-label="${labels[key]} for Video ${currentVideoId}"></label><div class="video-setting-actions"><button class="button button-secondary" type="button" data-override-setting="${key}">Save override</button><button class="button button-secondary" type="button" data-reset-setting="${key}" ${setting.source === 'inherited' ? 'disabled' : ''}>Use project default</button></div></div>`;
    }).join('');
    container.innerHTML = `<div class="settings-section-head"><div><p class="eyebrow">Selected exact video</p><h3>${escapeHTML(currentVideoName)} · Video ${currentVideoId}</h3></div><span class="source-badge">Default revision ${projectSettings.project_defaults_revision}</span></div><div class="video-setting-list">${rows}</div>`;
  }

  function updateManagedClipWarning(select) {
    const card = select.closest('.project-video-card');
    if (!card) return;
    let warning = card.querySelector('[data-managed-quality-warning]');
    const shouldWarn = ['5','ai'].includes(select.value);
    if (shouldWarn && !warning) {
      warning = document.createElement('small');
      warning.className = 'quality-warning';
      warning.dataset.managedQualityWarning = 'true';
      warning.textContent = 'We may return fewer clips when weaker distinct moments do not pass the quality gates.';
      select.closest('label').insertAdjacentElement('afterend', warning);
    } else if (!shouldWarn && warning) {
      warning.remove();
    }
  }

  async function loadProjectVideos(projectId, preferredVideoId = null) {
    const payload = await api(`videos.php?project_id=${encodeURIComponent(projectId)}`);
    projectVideos = payload.videos || [];
    projectRevision = Number(payload.project_revision || 0);
    let selected = projectVideos.find(video => Number(video.video_id) === Number(preferredVideoId || currentVideoId));
    if (!selected && projectVideos.length) selected = projectVideos[0];
    if (selected) {
      currentVideoId = Number(selected.video_id);
      currentVideoName = selected.name;
    } else {
      currentVideoId = null;
      currentVideoName = 'Selected video';
    }
    persistActiveContext();
    renderProjectVideos();
    await Promise.all([loadProjectSettings(projectId, selected?.video_id || null), loadGuidelines(projectId)]);
    return selected || null;
  }

  async function loadProjectSettings(projectId, videoId = currentVideoId) {
    const query = `project-settings.php?project_id=${encodeURIComponent(projectId)}${videoId ? `&video_id=${encodeURIComponent(videoId)}` : ''}`;
    projectSettings = await api(query);
    renderProjectDefaults();
    renderSelectedVideoSettings();
    return projectSettings;
  }

  function applyProjectFilters() {
    const query = document.querySelector('#project-search').value.trim().toLowerCase();
    const status = document.querySelector('#project-filter').value;
    document.querySelectorAll('.project-row').forEach(row => {
      const matchesQuery = row.dataset.projectName.includes(query);
      const projectStatus = row.dataset.projectStatus;
      const matchesStatus = status === 'All projects'
        || (status === 'Ready' && projectStatus === 'ready')
        || (status === 'Exported' && projectStatus === 'exported')
        || (status === 'In progress' && ['analyzing', 'draft'].includes(projectStatus));
      row.hidden = !(matchesQuery && matchesStatus);
    });
  }

  function renderCandidates() {
    const grid = document.querySelector('#candidate-grid');
    if (!candidates.length) {
      grid.innerHTML = '<p style="color:var(--muted)">No grounded candidate survived validation for this video.</p>';
      return;
    }
    grid.innerHTML = candidates.map((candidate, index) => {
      const liked = state.likedCandidates.includes(candidate.id);
      return `<article class="candidate-card">
        <div class="candidate-preview ${candidate.tone} ${candidate.previewUrl ? 'has-video' : ''}">
          ${candidate.previewUrl ? `<video src="${escapeHTML(candidate.previewUrl)}" controls playsinline preload="metadata"></video>` : ''}
          <span class="candidate-rank">0${index + 1}</span><span class="score-ring" style="--score:${candidate.score}"><strong>${candidate.score}</strong></span>
          <div class="preview-hook">${escapeHTML(candidate.hook).replace(/\n/g, '<br>')}</div>
        </div>
        <div class="candidate-body"><div class="candidate-title-row"><h2>${escapeHTML(candidate.title)}</h2><span class="candidate-duration">${candidate.duration}</span></div><p>${escapeHTML(candidate.summary)}</p><div class="score-chips">${candidate.chips.map(chip => `<span>${escapeHTML(chip)}</span>`).join('')}</div>
          <div class="candidate-actions"><button class="edit-candidate" type="button" data-route="editor" data-candidate-id="${candidate.id}"><svg aria-hidden="true"><use href="assets/icons.svg#spark"></use></svg>Edit clip</button><button class="like-candidate ${liked ? 'is-liked' : ''}" type="button" data-candidate-id="${candidate.id}" aria-label="${liked ? 'Unlike' : 'Like'} candidate">${liked ? '♥' : '♡'}</button><button type="button" data-toast="Why it ranked: ${escapeHTML(candidate.summary)}" aria-label="Why this candidate ranked">?</button></div>
        </div>
      </article>`;
    }).join('');
  }

  function secondsLabel(milliseconds) {
    const total = Math.max(0, Math.round(milliseconds / 1000));
    return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, '0')}`;
  }

  async function api(path, options = {}) {
    const method = String(options.method || 'GET').toUpperCase();
    const securityHeaders = method === 'GET' || method === 'HEAD' ? {} : { 'X-CSRF-Token': csrfToken };
    const response = await fetch(`api/${path}`, { credentials: 'same-origin', ...options, headers: { Accept: 'application/json', ...securityHeaders, ...(options.headers || {}) } });
    const type = response.headers.get('content-type') || '';
    const payload = type.includes('application/json') ? await response.json() : { message: await response.text() };
    if (!response.ok) {
      const error = new Error(payload.message || payload.error || `Request failed (${response.status})`);
      error.status = response.status;
      throw error;
    }
    return payload;
  }

  function mapCandidate(candidate) {
    const scores = candidate.scores || {};
    const chips = [
      ['Hook', scores.hook_strength],
      ['Clarity', scores.standalone_clarity],
      ['Truth', scores.truthfulness]
    ].filter(([, value]) => Number.isFinite(Number(value))).map(([label, value]) => `${label} ${Math.round(value)}`);
    return {
      id: Number(candidate.clip_candidate_id),
      projectId: Number(candidate.project_id),
      videoId: Number(candidate.video_id),
      score: Math.round(Number(candidate.personalized_score ?? candidate.overall_score)),
      title: candidate.title,
      duration: secondsLabel(Number(candidate.duration_ms)),
      hook: candidate.hook_text || candidate.title,
      summary: candidate.summary || 'Grounded candidate from the source video.',
      chips,
      tone: Number(candidate.rank_no) % 3 === 2 ? 'alt' : Number(candidate.rank_no) % 3 === 0 ? 'warm' : '',
      previewUrl: candidate.preview_url || null,
      sourceStartMs: Number(candidate.source_start_ms || 0),
      sourceEndMs: Number(candidate.source_end_ms || candidate.duration_ms),
      durationMs: Number(candidate.duration_ms)
    };
  }

  async function openEditor(candidateId) {
    const candidate = candidates.find(item => item.id === Number(candidateId));
    if (!candidate) throw new Error('Candidate is no longer available.');
    const payload = await api(`edits.php?candidate_id=${encodeURIComponent(candidateId)}`);
    const edit = payload.edit;
    if (Number(payload.candidate.video_id) !== Number(currentVideoId)) throw new Error('This clip belongs to a different selected video.');
    activeCandidateId = Number(candidateId);
    activeEditVersionId = edit?.edit_version_id ? Number(edit.edit_version_id) : null;
    editHistory = payload.history || [];
    const [musicPayload, commentPayload] = await Promise.all([api(`music.php?project_id=${encodeURIComponent(payload.candidate.project_id)}`), api(`comments.php?project_id=${encodeURIComponent(payload.candidate.project_id)}`)]);
    musicAssets = musicPayload.music_assets || [];
    reviewComments = commentPayload.comments || [];
    const committedState = edit?.state_snapshot || {};
    activeEditDraft = {
      start_ms: Number(edit?.source_start_ms ?? candidate.sourceStartMs),
      end_ms: Number(edit?.source_end_ms ?? candidate.sourceEndMs),
      hook_text: committedState.hook_text ?? payload.candidate.hook_text ?? candidate.hook,
      captions_enabled: edit ? Boolean(Number(edit.is_burned_in)) : state.captionsDefaultOn,
      caption_words_per_phrase: 4,
      caption_placement: edit?.placement || 'auto',
      source_text_policy: edit?.source_text_policy || 'auto',
      source_text_detected: Boolean(Number(edit?.source_text_detected || 0)),
      caption_cues: (payload.caption_cues || []).map(cue => ({ sequence_no: Number(cue.sequence_no), start_ms: Number(cue.start_ms), end_ms: Number(cue.end_ms), text: cue.cue_text, confidence: cue.confidence === null ? null : Number(cue.confidence) })),
      caption_overrides: [],
      reframe_mode: 'auto',
      music_asset_id: edit?.music_asset_id ? Number(edit.music_asset_id) : null,
      music_mix_percent: Number(edit?.mix_percent ?? 20),
      speech_ducking_enabled: edit ? Boolean(Number(edit.speech_ducking_enabled ?? 1)) : true,
      beat_sync_strength: edit?.beat_sync_strength || 'balanced'
    };
    activeCommittedState = structuredClone(activeEditDraft);
    activeEditPlan = null;
    if (payload.draft?.base_edit_version_id && Number(payload.draft.base_edit_version_id) === activeEditVersionId) {
      const draft = payload.draft.state_snapshot;
      activeEditDraft = { ...activeEditDraft, ...draft, start_ms: Number(draft.source_start_ms), end_ms: Number(draft.source_end_ms) };
      document.querySelector('#editor-draft-status').textContent = `Draft autosaved · revision ${Number(payload.draft.revision)}`;
    } else document.querySelector('#editor-draft-status').textContent = 'Committed version';
    document.querySelector('#editor-title').textContent = candidate.title;
    document.querySelector('#editor-version-label').textContent = `Candidate ${String(candidate.id).padStart(2, '0')} · version ${edit?.version_no || 0}`;
    document.querySelector('#editor-hook-preview').textContent = activeEditDraft.hook_text;
    document.querySelector('#editor-video-time').textContent = candidate.duration;
    const video = document.querySelector('#editor-video');
    if (candidate.previewUrl) {
      video.src = candidate.previewUrl;
      video.hidden = false;
    } else {
      video.removeAttribute('src');
      video.hidden = true;
    }
    setToolPanel('captions');
    navigate('editor');
  }

  function setProcessing(job) {
    const progress = Math.max(0, Math.min(100, Number(job.progress_percent || 0)));
    const labels = {
      queued: 'Waiting for the Python worker', claimed: 'Worker claimed the job', probing: 'Reading video streams',
      transcribing: 'Whisper is transcribing speech', sampling_frames: 'Sampling visual evidence', qwen_analysis: 'Qwen is understanding the story',
      validating_candidates: 'Grounding timestamps and claims', ranking: 'ClipRank is scoring candidates', rendering: 'FFmpeg is rendering vertical previews',
      saving_outputs: 'Saving previews to your project', complete: 'Complete', failed: 'Processing failed'
    };
    document.querySelector('#processing-progress-bar').style.width = `${progress}%`;
    document.querySelector('.processing-progress').setAttribute('aria-valuenow', String(Math.round(progress)));
    document.querySelector('#processing-percent').textContent = `${Math.round(progress)}%`;
    document.querySelector('#processing-stage').textContent = labels[job.stage_key] || job.stage_key || 'Working';
    const cancelButton = document.querySelector('#job-cancel');
    const retryButton = document.querySelector('#job-retry');
    cancelButton.hidden = !job.available_actions?.cancel;
    retryButton.hidden = !job.available_actions?.retry;
    cancelButton.disabled = Boolean(job.cancel_requested_at);
    if (job.video_id) {
      const visibleName = Number(job.video_id) === Number(currentVideoId) && currentVideoName ? `${currentVideoName} · ` : '';
      const jobLabel = job.processing_job_id ? ` · Job ${job.processing_job_id}` : '';
      document.querySelector('#processing-message').textContent = `${visibleName}Video ${job.video_id}${jobLabel}`;
    }
  }

  async function loadCandidates(projectId, videoId) {
    if (!videoId) throw new Error('Select the exact video before loading clips.');
    const payload = await api(`candidates.php?project_id=${encodeURIComponent(projectId)}&video_id=${encodeURIComponent(videoId)}`);
    if (Number(payload.video_id) !== Number(videoId)) throw new Error('The server returned a different video context.');
    candidates = payload.candidates.map(mapCandidate);
    renderCandidates();
    document.querySelector('#results-project-name').textContent = `${currentProjectName} · ${currentVideoName} · Video ${videoId}`;
    document.querySelector('#results-title').innerHTML = `${candidates.length} ${candidates.length === 1 ? 'clip' : 'clips'} worth <em>testing.</em>`;
  }

  async function loadLiveProjects() {
    const payload = await api('projects.php');
    const statusNames = { draft: 'Draft', analyzing: 'Analyzing', ready: 'Ready', editing: 'Editing', rendering: 'Analyzing', complete: 'Exported', failed: 'Failed' };
    const progressValues = { draft: 15, analyzing: 45, ready: 100, editing: 100, rendering: 82, complete: 100, failed: 0 };
    state.projects = payload.projects.map(project => ({
      id: Number(project.project_id), name: project.name,
      videoCount: Number(project.video_count || 0),
      videosRevision: Number(project.videos_revision || 0), settingsRevision: Number(project.settings_revision || 1),
      meta: `${Number(project.video_count || 0)} ${Number(project.video_count) === 1 ? 'video' : 'videos'} · ${project.status_key === 'ready' ? 'clips ready to review' : `${statusNames[project.status_key] || project.status_key} in MariaDB`}`,
      status: statusNames[project.status_key] || project.status_key,
      tone: project.status_key === 'analyzing' ? 'cyan' : '', progress: progressValues[project.status_key] ?? 0
    }));
    saveState();
    renderProjects();
  }

  async function loadPersonalization() {
    const [preferencePayload, consentPayload] = await Promise.all([
      api('preferences.php'),
      api(`training-consent.php?workspace_id=${encodeURIComponent(currentWorkspaceId)}`)
    ]);
    state.preferences = preferencePayload.preferences.map(item => {
      const value = item.preference_value || {};
      const seconds = value.target_ms ? Math.round(Number(value.target_ms) / 1000) : null;
      return {
        icon: item.preference_key === 'clip_duration' ? '⏱' : 'AI',
        name: item.display_name,
        value: seconds ? `${seconds} seconds · ${value.polarity || 'learned'}` : JSON.stringify(value),
        confidence: item.confidence >= 0.75 ? 'High confidence' : item.confidence >= 0.5 ? 'Medium confidence' : 'Learning'
      };
    });
    state.trainingConsent = consentPayload.consent?.decision === 'granted';
    document.querySelector('#training-consent').checked = state.trainingConsent;
    saveState();
    renderPreferences();
  }

  async function pollJob(jobId, expectedVideoId = currentJobVideoId) {
    while (currentJobId === jobId) {
      const payload = await api(`jobs.php?id=${encodeURIComponent(jobId)}`);
      if (expectedVideoId && Number(payload.job.video_id) !== Number(expectedVideoId)) throw new Error('Job context changed unexpectedly.');
      setProcessing(payload.job);
      if (payload.job.status_key === 'succeeded') {
        const completedVideoId = Number(payload.job.video_id);
        await loadLiveProjects();
        if (Number(currentProjectId) === Number(payload.job.project_id)) await loadProjectVideos(currentProjectId, currentVideoId);
        const project = state.projects.find(item => Number(item.id) === Number(payload.job.project_id));
        if (project) Object.assign(project, { status: 'Ready', progress: 100, meta: `${candidates.length} clips ready` });
        state.activeJobId = null;
        state.activeJobVideoId = null;
        currentJobId = null;
        currentJobVideoId = null;
        saveState();
        renderProjects();
        if (Number(currentVideoId) === completedVideoId) {
          await loadCandidates(payload.job.project_id, completedVideoId);
          navigate('results');
          showToast('Your real clips are ready to review.');
        } else {
          navigate('projects');
          showToast(`Video ${completedVideoId} finished. Your current selection was not changed.`);
        }
        return;
      }
      if (['failed', 'needs_review', 'dead_lettered'].includes(payload.job.status_key)) {
        document.querySelector('#processing-message').textContent = payload.job.error_message || 'Processing stopped safely. Review the typed status or retry when available.';
        return;
      }
      if (payload.job.status_key === 'cancelled') {
        state.activeJobId = null; state.activeJobVideoId = null; currentJobId = null; currentJobVideoId = null; saveState();
        document.querySelector('#processing-message').textContent = 'This job was cancelled before more output could be committed.';
        return;
      }
      await new Promise(resolve => setTimeout(resolve, 1500));
    }
  }

  document.querySelector('#job-cancel').addEventListener('click', async () => {
    if (!currentJobId) return;
    const button = document.querySelector('#job-cancel'); button.disabled = true;
    try {
      const payload = await api('jobs.php', { method: 'POST', body: JSON.stringify({ id: currentJobId, action: 'cancel', reason: 'Cancelled from the project workspace' }) });
      setProcessing(payload.job);
      if (payload.job.status_key !== 'cancelled') showToast('Cancellation requested. The worker will stop at the next safe checkpoint.');
      else { state.activeJobId = null; state.activeJobVideoId = null; currentJobId = null; currentJobVideoId = null; saveState(); }
    } catch (error) { showToast(error.message || 'The job could not be cancelled.'); }
  });

  document.querySelector('#job-retry').addEventListener('click', async () => {
    if (!currentJobId) return;
    const button = document.querySelector('#job-retry'); button.disabled = true;
    try {
      const payload = await api('jobs.php', { method: 'POST', body: JSON.stringify({ id: currentJobId, action: 'retry' }) });
      setProcessing(payload.job); showToast('Safe retry queued from the last server checkpoint.');
      await pollJob(currentJobId, currentJobVideoId);
    } catch (error) { showToast(error.message || 'The job could not be retried.'); button.disabled = false; }
  });

  function renderPreferences() {
    const list = document.querySelector('#preference-list');
    if (!state.preferences.length) {
      list.innerHTML = '<p style="color:var(--muted);padding:14px 0">No learned preferences yet. Your next choices will start rebuilding them.</p>';
      return;
    }
    list.innerHTML = state.preferences.map(item => `<div class="preference-item"><span class="preference-icon">${escapeHTML(item.icon)}</span><span><strong>${escapeHTML(item.name)}</strong><small>${escapeHTML(item.value)}</small></span><span class="confidence">${escapeHTML(item.confidence)}</span></div>`).join('');
  }

  function setToolPanel(name) {
    const renderer = toolPanels[name] || toolPanels.captions;
    document.querySelector('#tool-content').innerHTML = renderer();
    const words = document.querySelector('#editor-caption-words');
    if (words) words.value = String(activeEditDraft.caption_words_per_phrase);
    const placement = document.querySelector('#editor-caption-placement');
    if (placement) placement.value = activeEditDraft.caption_placement;
    const sourcePolicy = document.querySelector('#editor-source-text-policy');
    if (sourcePolicy) sourcePolicy.value = activeEditDraft.source_text_policy;
    const reframe = document.querySelector('#editor-reframe-mode');
    if (reframe) reframe.value = activeEditDraft.reframe_mode;
    const music = document.querySelector('#editor-music-asset');
    if (music) music.value = activeEditDraft.music_asset_id ? String(activeEditDraft.music_asset_id) : '';
    const beatStrength = document.querySelector('#editor-beat-strength');
    if (beatStrength) beatStrength.value = activeEditDraft.beat_sync_strength;
    document.querySelectorAll('[data-tool]').forEach(button => {
      const active = button.dataset.tool === name;
      button.classList.toggle('is-active', active);
      button.setAttribute('aria-selected', String(active));
    });
  }

  async function uploadEditorMusic(file) {
    if (!file || !currentProjectId) return;
    const form = new FormData();
    form.append('project_id', String(currentProjectId));
    form.append('music', file);
    const result = await api('music.php', { method: 'POST', body: form });
    activeEditDraft.music_asset_id = Number(result.media_asset_id);
    const musicPayload = await api(`music.php?project_id=${encodeURIComponent(currentProjectId)}`);
    musicAssets = musicPayload.music_assets || [];
    setToolPanel('audio');
    showToast('Music uploaded. Beats will be analyzed during render.');
  }

  async function addEditorComment() {
    const field = document.querySelector('#editor-comment');
    const body = field?.value.trim();
    if (!body || !currentProjectId) return;
    const video = document.querySelector('#editor-video');
    await api('comments.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ project_id: currentProjectId, body, timeline_ms: Math.round((video?.currentTime || 0) * 1000) }) });
    const payload = await api(`comments.php?project_id=${encodeURIComponent(currentProjectId)}`);
    reviewComments = payload.comments || [];
    setToolPanel('review');
    showToast('Comment saved.');
  }

  async function renderEditorChanges() {
    if (!activeCandidateId) throw new Error('Choose a candidate before rendering.');
    const button = document.querySelector('#render-edit');
    button.disabled = true;
    button.setAttribute('aria-busy', 'true');
    try {
      const result = await api('edits.php', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'commit', candidate_id: activeCandidateId, video_id: currentVideoId, expected_parent_edit_version_id: activeEditVersionId, request_id: crypto.randomUUID(), caption_style_id: 1, ...activeEditDraft })
      });
      currentJobId = Number(result.processing_job_id);
      currentJobVideoId = Number(result.video_id);
      state.activeJobId = currentJobId;
      state.activeJobVideoId = currentJobVideoId;
      saveState();
      navigate('processing');
      setProcessing({ stage_key: 'queued', progress_percent: 0, video_id: currentJobVideoId, processing_job_id: currentJobId });
      await pollJob(currentJobId, currentJobVideoId);
    } finally {
      button.disabled = false;
      button.removeAttribute('aria-busy');
    }
  }

  function currentDraftProposal() {
    const before = activeCommittedState || activeEditDraft;
    const evidence = [{ kind: 'user_instruction', start_ms: Number(activeEditDraft.start_ms), end_ms: Number(activeEditDraft.end_ms), reference: 'editor:current-draft' }];
    const actions = [];
    if (Number(before.start_ms) !== Number(activeEditDraft.start_ms) || Number(before.end_ms) !== Number(activeEditDraft.end_ms)) actions.push({ action_type: 'set_boundaries', scope: 'interval', parameters: { start_ms: Number(activeEditDraft.start_ms), end_ms: Number(activeEditDraft.end_ms) }, reason: 'Apply the user-selected source boundaries', evidence });
    if (before.hook_text !== activeEditDraft.hook_text) actions.push({ action_type: 'set_hook_text', scope: 'clip', parameters: { hook_text: activeEditDraft.hook_text }, reason: 'Apply the reviewed grounded hook text', evidence });
    if (before.caption_placement !== activeEditDraft.caption_placement) actions.push({ action_type: 'set_caption_placement', scope: 'clip', parameters: { placement: activeEditDraft.caption_placement }, reason: 'Apply the selected caption safe-zone placement', evidence });
    if (before.reframe_mode !== activeEditDraft.reframe_mode) actions.push({ action_type: 'set_reframe_mode', scope: 'clip', parameters: { mode: activeEditDraft.reframe_mode }, reason: 'Apply the selected reframe strategy', evidence });
    if (Number(before.music_mix_percent) !== Number(activeEditDraft.music_mix_percent) || Boolean(before.speech_ducking_enabled) !== Boolean(activeEditDraft.speech_ducking_enabled)) actions.push({ action_type: 'set_music_mix', scope: 'clip', parameters: { mix_percent: Number(activeEditDraft.music_mix_percent), speech_ducking_enabled: Boolean(activeEditDraft.speech_ducking_enabled) }, reason: 'Apply the selected bounded audio mix', evidence });
    if (!actions.length) throw new Error('Change a supported property before creating a plan.');
    const changed = new Set(actions.map(item => item.action_type));
    const preserved = [];
    if (!changed.has('set_boundaries')) preserved.push('boundaries');
    if (!changed.has('set_hook_text')) preserved.push('hook');
    if (!changed.has('set_caption_placement')) preserved.push('captions');
    if (!changed.has('set_reframe_mode')) preserved.push('reframe');
    if (!changed.has('set_music_mix')) preserved.push('music');
    return { schema_version: 'edit-plan-proposal.v1', actions, preserved_properties: preserved, assumptions: ['The current selected clip and parent version remain unchanged until execution'], reason: 'Apply only the reviewed editor draft changes', confirmation_required: true };
  }

  async function previewEditPlan() {
    const payload = await api('edit-plans.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'create', candidate_id: activeCandidateId, expected_parent_edit_version_id: activeEditVersionId, request_id: crypto.randomUUID(), idempotency_key: crypto.randomUUID(), proposal: currentDraftProposal(), locks: [] }) });
    activeEditPlan = payload.plan; setToolPanel('plan');
  }

  async function confirmEditPlan() {
    const payload = await api('edit-plans.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'confirm', edit_plan_id: Number(activeEditPlan.edit_plan_id) }) });
    activeEditPlan = payload.plan; setToolPanel('plan');
  }

  async function applyEditPlan() {
    const result = await api('edit-plans.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'execute', edit_plan_id: Number(activeEditPlan.edit_plan_id), execution_idempotency_key: crypto.randomUUID() }) });
    currentJobId = Number(result.processing_job_id); currentJobVideoId = currentVideoId; state.activeJobId = currentJobId; state.activeJobVideoId = currentJobVideoId; saveState();
    await openEditor(activeCandidateId); setToolPanel('history'); showToast('Validated plan applied as a new immutable version.');
  }

  function scheduleEditorDraft() {
    if (!activeCandidateId || !activeEditVersionId) return;
    const status = document.querySelector('#editor-draft-status');
    if (status) status.textContent = 'Unsaved draft';
    clearTimeout(editorDraftTimer);
    editorDraftTimer = setTimeout(() => saveEditorDraft().catch(error => showToast(error.message || 'Draft could not be saved.')), 700);
  }

  async function saveEditorDraft() {
    if (!activeCandidateId || !activeEditVersionId) return;
    const result = await api('edits.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'save_draft', candidate_id: activeCandidateId, video_id: currentVideoId, expected_parent_edit_version_id: activeEditVersionId, request_id: crypto.randomUUID(), ...activeEditDraft }) });
    const status = document.querySelector('#editor-draft-status');
    if (status) status.textContent = `Draft autosaved · revision ${Number(result.draft.revision)}`;
  }

  async function restoreEditVersion(targetVersionId, action) {
    if (!activeCandidateId || !activeEditVersionId) return;
    const result = await api('edits.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action, candidate_id: activeCandidateId, video_id: currentVideoId, expected_parent_edit_version_id: activeEditVersionId, target_edit_version_id: Number(targetVersionId), request_id: crypto.randomUUID() }) });
    activeEditVersionId = Number(result.edit_version_id);
    await openEditor(activeCandidateId);
    setToolPanel('history');
    showToast(action === 'undo' ? 'Undo created a new committed version.' : 'Checkpoint restored as a new version.');
  }

  function setMode(mode) {
    activeMode = mode;
    document.querySelectorAll('[data-mode]').forEach(button => {
      const active = button.dataset.mode === mode;
      button.classList.toggle('is-active', active);
      button.setAttribute('aria-pressed', String(active));
    });
    document.querySelector('#advanced-panel').hidden = mode !== 'advanced';
  }

  async function handleCreate(event) {
    event.preventDefault();
    const file = document.querySelector('#video-file').files[0];
    const url = document.querySelector('#video-url').value.trim();
    if ((!file || !selectedVideoValid) && !url) {
      showToast('Choose a video or paste a link first.');
      document.querySelector('#choose-video-button').focus();
      return;
    }
    if (!file && url) {
      showToast('Link importing is not connected yet. Upload the video file for this local version.');
      return;
    }
    const sourceName = file ? file.name.replace(/\.[^/.]+$/, '') : 'Imported video';
    const submit = event.submitter || document.querySelector('#create-form [type="submit"]');
    submit.disabled = true;
    submit.setAttribute('aria-busy', 'true');
    try {
      pendingUploadRequestId ||= crypto.randomUUID();
      const upload = new FormData();
      upload.append('video', file);
      upload.append('workspace_id', String(currentWorkspaceId));
      upload.append('project_name', sourceName);
      upload.append('video_name', sourceName);
      upload.append('request_id', pendingUploadRequestId);
      if (addToProjectId) upload.append('project_id', String(addToProjectId));
      upload.append('objective', document.querySelector('#goal').value);
      upload.append('target_platform', document.querySelector('#platform').value);
      const uploaded = await api('uploads.php', { method: 'POST', body: upload });
      pendingUploadRequestId = null;
      currentProjectId = Number(uploaded.project_id);
      currentVideoId = Number(uploaded.video_id);
      currentVideoName = sourceName;
      if (!addToProjectId) currentProjectName = sourceName;
      persistActiveContext();
      const existingProject = state.projects.find(item => Number(item.id) === currentProjectId);
      const project = { id: currentProjectId, name: currentProjectName, meta: `${existingProject?.videoCount || (addToProjectId ? 'Multiple' : 1)} videos · queued for local AI processing`, status: 'Analyzing', tone: 'cyan', progress: 0 };
      state.projects = [project, ...state.projects.filter(item => Number(item.id) !== currentProjectId)];
      saveState();
      renderProjects();

      const durationChoice = document.querySelector('#duration').value;
      const durationMap = {
        'Under 15 sec': [3000, 15000], '15 to 30 sec': [15000, 30000], '30 to 60 sec': [30000, 60000],
        '60 to 90 sec': [60000, 90000], 'Auto — 15 to 45 sec': [15000, 45000]
      };
      const [minDuration, maxDuration] = durationMap[durationChoice] || durationMap['Auto — 15 to 45 sec'];
      const energyValues = { 1: 'calm', 2: 'balanced', 3: 'energetic' };
      const clipChoice = document.querySelector('#clip-count').value;
      const clipCountMode = clipChoice === 'ai' ? 'ai' : 'fixed';
      const clipCount = clipChoice === 'ai' ? 5 : Number(clipChoice);
      const generation = await api('generations.php', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          project_id: currentProjectId, video_id: currentVideoId, request_id: crypto.randomUUID(), target_platform: document.querySelector('#platform').value,
          objective: document.querySelector('#goal').value, niche: document.querySelector('#niche').value,
          min_duration_ms: minDuration, max_duration_ms: maxDuration, candidate_count: clipCount, clip_count_mode: clipCountMode, mode: activeMode,
          edit_intensity: energyValues[document.querySelector('#energy').value] || 'balanced',
          additional_instructions: document.querySelector('#instructions').value
        })
      });
      currentJobId = Number(generation.processing_job_id);
      currentJobVideoId = Number(generation.video_id);
      state.activeJobId = currentJobId;
      state.activeJobVideoId = currentJobVideoId;
      addToProjectId = null;
      document.querySelector('#create-context-label').textContent = 'New project';
      saveState();
      navigate('processing');
      setProcessing({ stage_key: 'queued', progress_percent: 0, video_id: currentJobVideoId, processing_job_id: currentJobId });
      await pollJob(currentJobId, currentJobVideoId);
    } catch (error) {
      showToast(error.message || 'The local pipeline could not start.');
      document.querySelector('#processing-message').textContent = error.message || 'Processing failed.';
    } finally {
      submit.disabled = false;
      submit.removeAttribute('aria-busy');
    }
  }

  async function createEmptyProject(event) {
    event.preventDefault();
    const form = event.currentTarget;
    const button = form.querySelector('[type="submit"]');
    form.dataset.requestId ||= crypto.randomUUID();
    button.disabled = true;
    try {
      const payload = await api('projects.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({
        workspace_id: currentWorkspaceId, request_id: form.dataset.requestId,
        name: document.querySelector('#empty-project-name').value.trim(), objective: document.querySelector('#empty-project-objective').value.trim(),
        target_platform: document.querySelector('#empty-project-platform').value
      }) });
      delete form.dataset.requestId;
      await loadLiveProjects();
      const project = state.projects.find(item => Number(item.id) === Number(payload.project_id));
      currentProjectId = Number(payload.project_id); currentProjectName = project?.name || document.querySelector('#empty-project-name').value.trim();
      currentVideoId = null; currentVideoName = 'No video selected'; projectVideos = []; selectedBatchVideoIds.clear();
      persistActiveContext(); renderProjectVideos(); await Promise.all([loadProjectSettings(currentProjectId, null), loadGuidelines(currentProjectId)]); navigate('projects');
      form.reset(); document.querySelector('#empty-project-objective').value = 'Grow reach';
      showToast(payload.idempotent_replay ? 'Existing project request reopened.' : 'Empty project created. Add a video when ready.');
    } finally { button.disabled = false; }
  }

  async function saveProjectDefaults(event) {
    event.preventDefault();
    if (!currentProjectId || !projectSettings?.defaults) return;
    await api('project-settings.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({
      action: 'defaults', project_id: currentProjectId, expected_revision: Number(projectSettings.defaults.revision), settings: {
        target_platform: document.querySelector('#default-target-platform').value, objective: document.querySelector('#default-objective').value.trim(),
        min_duration_ms: Math.round(Number(document.querySelector('#default-min-duration').value) * 1000), max_duration_ms: Math.round(Number(document.querySelector('#default-max-duration').value) * 1000),
        edit_intensity: document.querySelector('#default-edit-intensity').value
      }
    }) });
    await loadProjectSettings(currentProjectId, currentVideoId); await loadLiveProjects();
    showToast('Project defaults saved. Inheriting videos now resolve this revision.');
  }

  async function runBatchGeneration() {
    if (!currentProjectId || !selectedBatchVideoIds.size) return;
    const button = document.querySelector('#batch-generate-videos'); button.disabled = true;
    try {
      const payload = await api('batch-generations.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ project_id: currentProjectId, video_ids: [...selectedBatchVideoIds], expected_project_revision: projectRevision, request_id: crypto.randomUUID() }) });
      await loadProjectVideos(currentProjectId, currentVideoId);
      showToast(`${payload.items.length} exact-video jobs queued. Each has its own snapshot.`);
    } finally { button.disabled = selectedBatchVideoIds.size === 0; }
  }

  async function uploadGuideline(event) {
    event.preventDefault();
    if (!currentProjectId) return;
    const form = event.currentTarget; const button = form.querySelector('[type="submit"]'); const file = document.querySelector('#guideline-file').files[0];
    if (!file) { showToast('Choose a PDF, DOCX, TXT, or Markdown file.'); return; }
    form.dataset.requestId ||= crypto.randomUUID(); button.disabled = true;
    try {
      const payload = new FormData(); payload.append('project_id', String(currentProjectId)); payload.append('request_id', form.dataset.requestId); payload.append('guideline', file);
      const created = await api('guidelines.php', { method: 'POST', body: payload });
      delete form.dataset.requestId; form.reset(); await loadGuidelines(currentProjectId);
      showToast(created.idempotent_replay ? 'This guideline upload was already stored.' : `Guideline version ${created.version_no} queued for safe extraction.`);
    } finally { button.disabled = !guidelineCenter.can_manage; }
  }

  async function pasteGuideline(event) {
    event.preventDefault();
    if (!currentProjectId) return;
    const form = event.currentTarget; const button = form.querySelector('[type="submit"]'); const text = document.querySelector('#guideline-paste-text').value;
    form.dataset.requestId ||= crypto.randomUUID(); button.disabled = true;
    try {
      const created = await api('guidelines.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ project_id: currentProjectId, request_id: form.dataset.requestId, text }) });
      delete form.dataset.requestId; form.reset(); await loadGuidelines(currentProjectId);
      showToast(created.idempotent_replay ? 'This pasted guideline was already stored.' : `Pasted guideline version ${created.version_no} queued.`);
    } finally { button.disabled = !guidelineCenter.can_manage; }
  }

  async function startCampaignRuleExtraction(guidelineVersionId, button) {
    button.disabled = true;
    try {
      const created = await api('campaign-rules.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ project_id: currentProjectId, guideline_version_id: Number(guidelineVersionId), request_id: crypto.randomUUID() }) });
      await loadCampaignRules(currentProjectId);
      showToast(created.idempotent_replay ? 'The exact extraction request already exists.' : 'Proposed-rule extraction queued with frozen context.');
    } finally { button.disabled = !guidelineCenter.can_manage; }
  }

  document.addEventListener('click', async event => {
    const releaseControl = event.target.closest('[data-release-action]');
    if (releaseControl) {
      releaseControl.disabled = true;
      try { await changeRelease(releaseControl.dataset.releaseAction); }
      catch (error) { showToast(error.message || 'Release operation failed safely.'); releaseControl.disabled = false; }
      return;
    }
    const routeControl = event.target.closest('[data-route]');
    if (routeControl) {
      event.preventDefault();
      if (routeControl.matches('.edit-candidate')) {
        openEditor(Number(routeControl.dataset.candidateId)).catch(error => showToast(error.message));
        return;
      }
      if (routeControl.dataset.route === 'create') {
        addToProjectId = null;
        resetVideoUploadForm();
        document.querySelector('#create-context-label').textContent = 'New project';
        document.querySelector('#create-title').innerHTML = 'Turn one video into <em>many ideas.</em>';
      }
      navigate(routeControl.dataset.route);
      return;
    }

    const toastControl = event.target.closest('[data-toast]');
    if (toastControl) showToast(toastControl.dataset.toast);

    const analysisDetails = event.target.closest('#analysis-details-button');
    if (analysisDetails) {
      const panel = document.querySelector('#analysis-details-panel');
      panel.hidden = !panel.hidden;
      analysisDetails.setAttribute('aria-expanded', String(!panel.hidden));
      analysisDetails.textContent = panel.hidden ? 'Details' : 'Hide';
    }

    const playControl = event.target.closest('.play-button');
    if (playControl) {
      const playing = playControl.getAttribute('aria-pressed') !== 'true';
      const editorVideo = document.querySelector('#editor-video');
      playControl.setAttribute('aria-pressed', String(playing));
      playControl.setAttribute('aria-label', playing ? 'Pause preview' : 'Play preview');
      playControl.querySelector('use').setAttribute('href', `assets/icons.svg#${playing ? 'pause' : 'play'}`);
      document.querySelector('.editor-shell').classList.toggle('is-playing', playing);
      if (playing) editorVideo.play().catch(() => {}); else editorVideo.pause();
    }

    const exportControl = event.target.closest('[data-export]');
    if (exportControl) {
      if (exportControl.dataset.exportReady === 'true') {
        delete exportControl.dataset.exportReady;
        return;
      }
      event.preventDefault();
      const generatedAt = new Date().toISOString();
      const accountData = await api('account-data.php');
      if (exportControl.dataset.export === 'learning') {
        prepareJSONDownload(exportControl, 'takeclipps-learning-data.json', { generatedAt, preferences: accountData.preferences, training_consents: accountData.training_consents });
        showToast('Learning data downloaded.');
      } else {
        prepareJSONDownload(exportControl, 'takeclipps-account-data.json', accountData);
        showToast('Account data downloaded.');
      }
      exportControl.dataset.exportReady = 'true';
      exportControl.click();
    }

    if (event.target.closest('#notifications-button')) {
      try {
        const payload = await api('notifications.php');
        showToast(payload.unread_count ? `${payload.unread_count} unread: ${payload.notifications[0].title}` : 'You’re all caught up.');
        if (payload.unread_count) await api('notifications.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: '{}' });
      } catch (error) { showToast(error.message || 'Notifications could not be loaded.'); }
    }

    if (event.target.closest('#add-project-video')) {
      if (!currentProjectId) return;
      addToProjectId = currentProjectId;
      resetVideoUploadForm();
      document.querySelector('#create-context-label').textContent = `Add video to ${currentProjectName}`;
      document.querySelector('#create-title').innerHTML = 'Add another source with an <em>independent identity.</em>';
      navigate('create');
      return;
    }

    const selectVideo = event.target.closest('[data-select-video]');
    if (selectVideo) {
      const video = projectVideos.find(item => Number(item.video_id) === Number(selectVideo.dataset.selectVideo));
      if (!video) return;
      currentVideoId = Number(video.video_id);
      currentVideoName = video.name;
      persistActiveContext();
      renderProjectVideos();
      await loadProjectSettings(currentProjectId, currentVideoId);
      if (video.status === 'ready') {
        loadCandidates(currentProjectId, currentVideoId).then(() => navigate('results')).catch(error => showToast(error.message));
      } else {
        showToast(`Selected Video ${currentVideoId}. Generate or wait for this exact source.`);
      }
      return;
    }

    const renameVideo = event.target.closest('[data-rename-video]');
    if (renameVideo) {
      const videoId = Number(renameVideo.dataset.renameVideo);
      const input = document.querySelector(`[data-video-name="${CSS.escape(String(videoId))}"]`);
      const name = input?.value.trim();
      if (!name) { showToast('Video name cannot be empty.'); return; }
      try {
        await api('videos.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'rename', project_id: currentProjectId, video_id: videoId, name }) });
        await loadProjectVideos(currentProjectId, currentVideoId);
        showToast(`Video ${videoId} renamed. Its identity did not change.`);
      } catch (error) { showToast(error.message || 'Video could not be renamed.'); }
      return;
    }

    const saveVideoCount = event.target.closest('[data-save-video-count]');
    if (saveVideoCount) {
      const videoId = Number(saveVideoCount.dataset.saveVideoCount);
      const select = document.querySelector(`[data-video-count="${CSS.escape(String(videoId))}"]`);
      const mode = select.value === 'ai' ? 'ai' : 'fixed';
      const count = mode === 'ai' ? 5 : Number(select.value);
      try {
        await api('videos.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'settings', project_id: currentProjectId, video_id: videoId, clip_count_mode: mode, requested_clip_count: count }) });
        await loadProjectVideos(currentProjectId, currentVideoId);
        showToast(`Video ${videoId} clip ceiling saved. Quality gates may return fewer.`);
      } catch (error) { showToast(error.message || 'Clip limit could not be saved.'); }
      return;
    }

    const moveVideo = event.target.closest('[data-move-video]');
    if (moveVideo) {
      const videoId = Number(moveVideo.dataset.moveVideo);
      const from = projectVideos.findIndex(item => Number(item.video_id) === videoId);
      const to = from + Number(moveVideo.dataset.direction);
      if (from < 0 || to < 0 || to >= projectVideos.length) return;
      const ordered = projectVideos.map(item => Number(item.video_id));
      [ordered[from], ordered[to]] = [ordered[to], ordered[from]];
      try {
        const payload = await api('videos.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'reorder', project_id: currentProjectId, ordered_video_ids: ordered, expected_project_revision: projectRevision }) });
        projectVideos = payload.videos;
        projectRevision = Number(payload.project_revision);
        renderProjectVideos();
        showToast('Video order saved. Video identities are unchanged.');
      } catch (error) { showToast(error.message || 'Video order could not be saved.'); }
      return;
    }

    const overrideSetting = event.target.closest('[data-override-setting]');
    if (overrideSetting) {
      const key = overrideSetting.dataset.overrideSetting;
      const input = document.querySelector(`[data-setting-value="${CSS.escape(key)}"]`);
      try {
        projectSettings = await api('project-settings.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'override', project_id: currentProjectId, video_id: currentVideoId, setting_key: key, value: input.value }) });
        projectSettings.defaults ||= (await api(`project-settings.php?project_id=${encodeURIComponent(currentProjectId)}`)).defaults;
        renderSelectedVideoSettings(); showToast(`${key.replaceAll('_',' ')} is now Overridden for Video ${currentVideoId}.`);
      } catch (error) { showToast(error.message || 'Override could not be saved.'); }
      return;
    }

    const resetSetting = event.target.closest('[data-reset-setting]');
    if (resetSetting) {
      const key = resetSetting.dataset.resetSetting;
      try {
        projectSettings = await api('project-settings.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'reset', project_id: currentProjectId, video_id: currentVideoId, setting_key: key }) });
        projectSettings.defaults ||= (await api(`project-settings.php?project_id=${encodeURIComponent(currentProjectId)}`)).defaults;
        renderSelectedVideoSettings(); showToast(`${key.replaceAll('_',' ')} now Inherits the current project default.`);
      } catch (error) { showToast(error.message || 'Override could not be reset.'); }
      return;
    }

    if (event.target.closest('#batch-generate-videos')) {
      runBatchGeneration().catch(error => showToast(error.message || 'Batch generation could not start.'));
      return;
    }

    const guidelineControl = event.target.closest('[data-select-guideline]');
    if (guidelineControl) {
      try {
        const versionId = Number(guidelineControl.dataset.selectGuideline);
        await api('guidelines.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'select_current', project_id: currentProjectId, guideline_version_id: versionId }) });
        await loadGuidelines(currentProjectId);
        showToast(`Version ${versionId} is the current document source. No AI rules were confirmed.`);
      } catch (error) { showToast(error.message || 'Guideline source could not be selected.'); }
      return;
    }

    const extractRules = event.target.closest('[data-extract-guideline-rules]');
    if (extractRules) {
      startCampaignRuleExtraction(Number(extractRules.dataset.extractGuidelineRules), extractRules).catch(error => showToast(error.message || 'Rule extraction could not start.'));
      return;
    }

    const ruleJobAction = event.target.closest('[data-rule-job-action]');
    if (ruleJobAction) {
      ruleJobAction.disabled = true;
      try {
        await api('jobs.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ id: Number(ruleJobAction.dataset.jobId), action: ruleJobAction.dataset.ruleJobAction, reason: 'Campaign guideline extraction action' }) });
        await loadCampaignRules(currentProjectId); showToast(`Extraction ${ruleJobAction.dataset.ruleJobAction} recorded safely.`);
      } catch (error) { showToast(error.message || 'Job action failed safely.'); ruleJobAction.disabled = false; }
      return;
    }

    const saveRuleReview = event.target.closest('[data-save-rule-review]');
    if (saveRuleReview) {
      const card = saveRuleReview.closest('[data-rule-proposal]');
      const decision = card.querySelector('[data-rule-decision]').value;
      if (!decision) { showToast('Choose Accepted, Edited, or Rejected before saving.'); return; }
      saveRuleReview.disabled = true;
      try {
        const payload = {
          action: 'save_review', project_id: currentProjectId,
          batch_id: Number(card.dataset.ruleBatchId), proposal_id: Number(card.dataset.ruleProposal), decision,
          category: card.querySelector('[data-rule-category]').value,
          normalized_wording: card.querySelector('[data-rule-wording]').value.trim(),
          applicability_scope: card.querySelector('[data-rule-scope]').value,
          uncertainty_disposition: card.querySelector('[data-rule-disposition]').value
        };
        await api('campaign-rule-confirmations.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
        await loadCampaignRules(currentProjectId); showToast(`${decision[0].toUpperCase()}${decision.slice(1)} review saved. It is still not active.`);
      } catch (error) { showToast(error.message || 'Review failed safely.'); saveRuleReview.disabled = false; }
      return;
    }

    const confirmRuleBatch = event.target.closest('[data-confirm-rule-batch]');
    if (confirmRuleBatch) {
      confirmRuleBatch.disabled = true;
      try {
        const result = await api('campaign-rule-confirmations.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'confirm', project_id: currentProjectId, batch_id: Number(confirmRuleBatch.dataset.confirmRuleBatch), expected_active_version_id: campaignRuleCenter.active_campaign_rule_version_id, expected_active_revision: Number(campaignRuleCenter.active_revision || 0), request_id: crypto.randomUUID() }) });
        await loadCampaignRules(currentProjectId); showToast(result.activation_blocked_by_conflicts ? `Version ${result.version_no} was preserved but blocking conflicts must be resolved before activation.` : `Confirmed rule version ${result.version_no} is Active for future generation.`);
      } catch (error) { await loadCampaignRules(currentProjectId).catch(() => {}); showToast(error.message || 'Confirmation failed safely. Refresh the review and try again.'); }
      return;
    }

    const archiveVideo = event.target.closest('[data-archive-video]');
    if (archiveVideo) {
      pendingArchiveVideoId = Number(archiveVideo.dataset.archiveVideo);
      document.querySelector('#archive-video-dialog').showModal();
      return;
    }

    if (event.target.closest('#delete-account')) {
      const dialog = document.querySelector('#delete-account-dialog');
      const confirmation = document.querySelector('#deletion-confirmation');
      confirmation.value = '';
      dialog.showModal();
      requestAnimationFrame(() => confirmation.focus());
    }

    const projectControl = event.target.closest('[data-open-project]');
    if (projectControl) {
      const projectId = Number(projectControl.dataset.openProject);
      const project = state.projects.find(item => Number(item.id) === projectId);
      if (project) {
        currentProjectId = projectId;
        currentProjectName = project.name;
        navigate('projects');
        loadProjectVideos(projectId).catch(error => showToast(error.message));
      }
      return;
    }

    const modeControl = event.target.closest('[data-mode]');
    if (modeControl) setMode(modeControl.dataset.mode);

    const toolControl = event.target.closest('[data-tool]');
    if (toolControl) setToolPanel(toolControl.dataset.tool);

    const captionStyle = event.target.closest('.caption-style');
    if (captionStyle) {
      captionStyle.parentElement.querySelectorAll('.caption-style').forEach(button => button.classList.toggle('is-active', button === captionStyle));
      showToast('Caption style updated.');
    }

    if (event.target.closest('#render-edit')) {
      renderEditorChanges().catch(error => showToast(error.message || 'Render failed.'));
    }
    if (event.target.closest('#add-editor-comment')) addEditorComment().catch(error => showToast(error.message || 'Comment could not be saved.'));
    if (event.target.closest('#preview-edit-plan')) previewEditPlan().catch(error => showToast(error.message || 'Plan preview failed safely.'));
    if (event.target.closest('#confirm-edit-plan')) confirmEditPlan().catch(error => showToast(error.message || 'Plan confirmation failed.'));
    if (event.target.closest('#apply-edit-plan')) applyEditPlan().catch(error => showToast(error.message || 'Plan execution failed safely.'));
    const undoControl = event.target.closest('.undo-edit-version');
    if (undoControl) restoreEditVersion(undoControl.dataset.targetVersionId, 'undo').catch(error => showToast(error.message || 'Undo failed.'));
    const restoreControl = event.target.closest('.restore-edit-version');
    if (restoreControl) restoreEditVersion(restoreControl.dataset.targetVersionId, 'restore').catch(error => showToast(error.message || 'Restore failed.'));

    const likeControl = event.target.closest('.like-candidate');
    if (likeControl) {
      const id = Number(likeControl.dataset.candidateId);
      state.likedCandidates = state.likedCandidates.includes(id) ? state.likedCandidates.filter(item => item !== id) : [...state.likedCandidates, id];
      saveState();
      renderCandidates();
      showToast(state.likedCandidates.includes(id) ? 'Saved. Your personal ranker learned from this choice.' : 'Like removed from your preferences.');
      if (currentProjectId) api('feedback.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ project_id: currentProjectId, clip_candidate_id: id, client_event_id: crypto.randomUUID(), feedback_type: state.likedCandidates.includes(id) ? 'candidate_liked' : 'candidate_disliked', action: state.likedCandidates.includes(id) ? 'liked' : 'disliked', source_surface: 'candidate_results' }) }).then(loadPersonalization).catch(error => showToast(error.message || 'Feedback could not be saved.'));
    }
  });

  document.addEventListener('input', event => {
    if (event.target.id === 'editor-hook-text') {
      activeEditDraft.hook_text = event.target.value;
      document.querySelector('#editor-hook-preview').textContent = event.target.value;
    }
    if (event.target.id === 'editor-start-seconds') activeEditDraft.start_ms = Math.max(0, Math.round(Number(event.target.value) * 1000));
    if (event.target.id === 'editor-end-seconds') activeEditDraft.end_ms = Math.max(1, Math.round(Number(event.target.value) * 1000));
    if (event.target.id === 'editor-music-mix') {
      activeEditDraft.music_mix_percent = Number(event.target.value);
      const label = document.querySelector('#editor-mix-label');
      if (label) label.textContent = `${event.target.value}%`;
    }
    if (event.target.classList.contains('editor-caption-cue')) {
      const sequence = Number(event.target.dataset.sequenceNo);
      const cue = activeEditDraft.caption_cues.find(item => item.sequence_no === sequence);
      if (cue) cue.text = event.target.value;
      const existing = activeEditDraft.caption_overrides.find(item => item.sequence_no === sequence);
      if (existing) existing.text = event.target.value;
      else activeEditDraft.caption_overrides.push({ sequence_no: sequence, text: event.target.value });
    }
    if (event.target.closest('.editor-view')) scheduleEditorDraft();
  });

  document.addEventListener('change', event => {
    if (event.target.matches('[data-batch-video]')) {
      const videoId = Number(event.target.dataset.batchVideo);
      if (event.target.checked) selectedBatchVideoIds.add(videoId); else selectedBatchVideoIds.delete(videoId);
      document.querySelector('#batch-generate-videos').disabled = selectedBatchVideoIds.size === 0;
    }
    if (event.target.matches('[data-video-count]')) updateManagedClipWarning(event.target);
    if (event.target.id === 'editor-captions-enabled') activeEditDraft.captions_enabled = event.target.checked;
    if (event.target.id === 'editor-caption-words') activeEditDraft.caption_words_per_phrase = Number(event.target.value);
    if (event.target.id === 'editor-caption-placement') activeEditDraft.caption_placement = event.target.value;
    if (event.target.id === 'editor-source-text-policy') activeEditDraft.source_text_policy = event.target.value;
    if (event.target.id === 'editor-reframe-mode') activeEditDraft.reframe_mode = event.target.value;
    if (event.target.id === 'editor-music-asset') activeEditDraft.music_asset_id = event.target.value ? Number(event.target.value) : null;
    if (event.target.id === 'editor-speech-ducking') activeEditDraft.speech_ducking_enabled = event.target.checked;
    if (event.target.id === 'editor-beat-strength') activeEditDraft.beat_sync_strength = event.target.value;
    if (event.target.id === 'editor-music-file' && event.target.files[0]) uploadEditorMusic(event.target.files[0]).catch(error => showToast(error.message || 'Music upload failed.'));
    if (event.target.closest('.editor-view') && event.target.id !== 'editor-music-file') scheduleEditorDraft();
  });

  document.querySelector('#create-form').addEventListener('submit', handleCreate);
  document.querySelector('#empty-project-form').addEventListener('submit', event => createEmptyProject(event).catch(error => showToast(error.message || 'Project could not be created.')));
  document.querySelector('#project-defaults-form').addEventListener('submit', event => saveProjectDefaults(event).catch(error => showToast(error.message || 'Project defaults could not be saved.')));
  document.querySelector('#guideline-upload-form').addEventListener('submit', event => uploadGuideline(event).catch(error => showToast(error.message || 'Guideline upload failed.')));
  document.querySelector('#guideline-paste-form').addEventListener('submit', event => pasteGuideline(event).catch(error => showToast(error.message || 'Guideline text could not be saved.')));
  document.querySelector('#scan-rule-conflicts').addEventListener('click', event => { event.currentTarget.disabled = true; scanSelectedRuleVersion().catch(error => showToast(error.message || 'Conflict scan failed safely.')).finally(() => { event.currentTarget.disabled = false; }); });
  document.querySelector('#conflict-version-select').addEventListener('change', renderCampaignConflicts);
  document.querySelector('#campaign-conflict-resolution').addEventListener('submit', async event => {
    event.preventDefault(); const form = event.currentTarget; const decisions = [];
    for (const card of document.querySelectorAll('[data-conflict-card]')) {
      const select = card.querySelector('[data-conflict-decision]'); if (!select) continue;
      if (!select.value) { showToast('Choose a resolution for every blocking conflict.'); return; }
      const decision = { conflict_id: Number(select.dataset.conflictId), decision: select.value };
      if (select.value.startsWith('edit_')) { const wording = card.querySelector('[data-conflict-edit]').value.trim(); if (!wording) { showToast('Enter the edited rule wording.'); return; } decision.edit = { normalized_wording: wording }; }
      decisions.push(decision);
    }
    const reason = document.querySelector('#conflict-resolution-reason').value.trim(); if (!reason) { showToast('Record why you chose this material resolution.'); return; }
    const button = form.querySelector('button'); button.disabled = true;
    try { const result = await api('campaign-rule-conflicts.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'resolve', project_id: currentProjectId, parent_campaign_rule_version_id: Number(form.dataset.parentVersionId), campaign_rule_conflict_scan_id: Number(form.dataset.scanId), expected_active_version_id: campaignRuleCenter.active_campaign_rule_version_id, expected_active_revision: Number(campaignRuleCenter.active_revision || 0), decisions, reason, request_id: crypto.randomUUID() }) }); await loadCampaignRules(currentProjectId); showToast(`User resolved conflicts in immutable version ${result.version_no}.`); }
    catch (error) { await loadCampaignRules(currentProjectId).catch(() => {}); showToast(error.message || 'Conflict resolution failed safely.'); }
    finally { button.disabled = false; }
  });
  document.querySelector('#campaign-rule-revalidation').addEventListener('submit', async event => {
    event.preventDefault(); const generationId = Number(document.querySelector('#revalidate-generation-id').value); const versionId = Number(document.querySelector('#conflict-version-select').value); if (!generationId || !versionId) { showToast('Choose a rule version and enter a generation run ID.'); return; }
    const button = event.currentTarget.querySelector('button'); button.disabled = true;
    try { await api('campaign-rule-conflicts.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'revalidate', project_id: currentProjectId, campaign_rule_version_id: versionId, target: { generation_run_id: generationId }, request_id: crypto.randomUUID() }) }); await loadCampaignRules(currentProjectId); showToast('Explicit revalidation result appended; original result preserved.'); }
    catch (error) { showToast(error.message || 'Revalidation failed safely.'); }
    finally { button.disabled = false; }
  });
  document.querySelector('#archive-video-cancel').addEventListener('click', () => { pendingArchiveVideoId = null; document.querySelector('#archive-video-dialog').close('cancel'); });
  document.querySelector('#archive-video-form').addEventListener('submit', async event => {
    event.preventDefault();
    const videoId = pendingArchiveVideoId;
    if (!videoId) return;
    try {
      await api('videos.php', { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'archive', project_id: currentProjectId, video_id: videoId }) });
      pendingArchiveVideoId = null;
      document.querySelector('#archive-video-dialog').close('confirmed');
      await loadProjectVideos(currentProjectId, Number(currentVideoId) === videoId ? null : currentVideoId);
      showToast(`Video ${videoId} removed. Other videos were not changed.`);
    } catch (error) { showToast(error.message || 'Video could not be removed.'); }
  });
  document.querySelector('#delete-account-cancel').addEventListener('click', () => document.querySelector('#delete-account-dialog').close('cancel'));
  document.querySelector('#delete-account-form').addEventListener('submit', async event => {
    event.preventDefault();
    const confirmation = document.querySelector('#deletion-confirmation');
    if (confirmation.value !== 'DELETE') {
      showToast('Type DELETE exactly to continue.');
      confirmation.focus();
      return;
    }
    try {
      const result = await api('deletion-requests.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ scope: 'account', confirmation: confirmation.value }) });
      document.querySelector('#delete-account-dialog').close('confirmed');
      showToast(`Deletion request #${result.deletion_request_id} is ${result.status}.`);
    } catch (error) { showToast(error.message || 'Deletion request could not be created.'); }
  });
  document.querySelector('#project-search').addEventListener('input', applyProjectFilters);
  document.querySelector('#project-filter').addEventListener('change', applyProjectFilters);
  const clipCount = document.querySelector('#clip-count');
  const updateClipCountWarning = () => {
    document.querySelector('#clip-count-warning').hidden = !['5','ai'].includes(clipCount.value);
  };
  clipCount.addEventListener('change', updateClipCountWarning);
  updateClipCountWarning();

  const videoFile = document.querySelector('#video-file');
  videoFile.addEventListener('change', () => {
    const file = videoFile.files[0];
    if (!file) return;
    selectedVideoValid = file.type.startsWith('video/');
    document.querySelector('#upload-title').textContent = file.name;
    document.querySelector('#upload-help').textContent = selectedVideoValid
      ? `${Math.max(file.size / 1048576, 0.1).toFixed(1)} MB · ready to analyze`
      : 'This file is not a supported video.';
    if (!selectedVideoValid) showToast('Choose an MP4, MOV, or WEBM video.');
  });

  const uploadZone = document.querySelector('#upload-zone');
  document.querySelector('#choose-video-button').addEventListener('click', () => videoFile.click());
  ['dragenter', 'dragover'].forEach(name => uploadZone.addEventListener(name, event => { event.preventDefault(); uploadZone.classList.add('is-dragging'); }));
  ['dragleave', 'drop'].forEach(name => uploadZone.addEventListener(name, event => { event.preventDefault(); uploadZone.classList.remove('is-dragging'); }));
  uploadZone.addEventListener('drop', event => {
    if (!event.dataTransfer.files[0]) return;
    const transfer = new DataTransfer(); transfer.items.add(event.dataTransfer.files[0]); videoFile.files = transfer.files; videoFile.dispatchEvent(new Event('change'));
  });

  const consent = document.querySelector('#training-consent');
  consent.checked = state.trainingConsent;
  consent.addEventListener('change', async () => {
    state.trainingConsent = consent.checked;
    saveState();
    try {
      await api('training-consent.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ workspace_id: currentWorkspaceId, decision: consent.checked ? 'granted' : 'withdrawn', scope: 'feedback_and_derived_text' }) });
      showToast(consent.checked ? 'Shared-model contribution granted. Private source video remains excluded.' : 'Contribution withdrawn. Future shared training use is disabled.');
    } catch (error) {
      consent.checked = !consent.checked;
      state.trainingConsent = consent.checked;
      saveState();
      showToast(error.message || 'Consent could not be saved.');
    }
  });

  const reduceMotion = document.querySelector('#reduce-motion');
  reduceMotion.checked = state.reduceMotion;
  document.documentElement.classList.toggle('reduce-motion', state.reduceMotion);
  reduceMotion.addEventListener('change', () => {
    state.reduceMotion = reduceMotion.checked;
    document.documentElement.classList.toggle('reduce-motion', state.reduceMotion);
    saveState();
    showToast(state.reduceMotion ? 'Reduced motion enabled.' : 'Standard motion enabled.');
  });

  const captionsDefault = document.querySelector('#captions-default');
  captionsDefault.checked = state.captionsDefaultOn;
  captionsDefault.addEventListener('change', () => {
    state.captionsDefaultOn = captionsDefault.checked;
    saveState();
    showToast(captionsDefault.checked ? 'Captions will start enabled.' : 'Default captions disabled.');
  });

  const language = document.querySelector('#language');
  language.value = state.language;
  language.addEventListener('change', () => {
    state.language = language.value;
    saveState();
    showToast(`Language preference saved: ${state.language}.`);
  });

  document.querySelector('#reset-preferences').addEventListener('click', async () => {
    try {
      await api('preferences.php', { method: 'DELETE' });
      state.preferences = [];
      saveState();
      renderPreferences();
      showToast('Personal preferences reset. Shared training records are handled separately.');
    } catch (error) {
      showToast(error.message || 'Preferences could not be reset.');
    }
  });

  window.addEventListener('hashchange', () => navigate(location.hash.slice(1), false));
  renderProjects();
  renderCandidates();
  renderPreferences();
  setToolPanel('captions');
  navigate(location.hash.slice(1) || 'home', false);
  async function initializeLiveSession() {
    const session = await api('auth/session.php');
    csrfToken = session.csrf_token;
    currentWorkspaceId = Number(session.workspace?.workspace_id || 1);
    const sessionUserId = Number(session.user?.user_id || 0);
    if (!sessionUserId) throw new Error('Authenticated session is missing its user identity.');
    if (Number(state.authenticatedUserId || 0) !== sessionUserId) resetAccountContext(sessionUserId);
    const profile = document.querySelector('.profile-chip');
    if (profile && session.user) profile.innerHTML = `<span class="avatar">${escapeHTML(session.user.display_name.slice(0, 2).toUpperCase())}</span><span><strong>${escapeHTML(session.user.display_name)}</strong><small>${escapeHTML(session.workspace?.name || 'Workspace')}</small></span>`;
    await Promise.all([loadLiveProjects(), loadPersonalization()]);
    if (currentJobId) {
      navigate('processing');
      await pollJob(currentJobId, currentJobVideoId);
    } else if (currentProjectId && location.hash.slice(1) === 'results') {
      await loadProjectVideos(currentProjectId, currentVideoId);
      await loadCandidates(currentProjectId, currentVideoId);
    } else if (currentProjectId && location.hash.slice(1) === 'projects') {
      await loadProjectVideos(currentProjectId, currentVideoId);
    } else if (location.hash.slice(1) === 'monitoring') {
      await loadMonitoring();
    } else if (location.hash.slice(1) === 'auth') {
      navigate('home');
    }
  }

  initializeLiveSession().catch(error => {
    document.querySelector('#processing-message').textContent = error.message || 'The local session could not start.';
    if (error.status === 401) navigate('auth'); else showToast(error.message || 'Open takeclipps through XAMPP to use the live pipeline.');
  });

  document.querySelector('#auth-switch').addEventListener('click', () => {
    authMode = authMode === 'login' ? 'register' : 'login';
    const registering = authMode === 'register';
    document.querySelector('#auth-name-row').hidden = !registering;
    document.querySelector('#auth-display-name').required = registering;
    document.querySelector('#auth-password').autocomplete = registering ? 'new-password' : 'current-password';
    document.querySelector('#auth-submit').textContent = registering ? 'Create account' : 'Sign in';
    document.querySelector('#auth-switch').textContent = registering ? 'I already have an account' : 'Create a free local account';
    document.querySelector('#auth-title').innerHTML = registering ? 'Create your <em>workspace.</em>' : 'Sign in to <em>create.</em>';
  });

  document.querySelector('#auth-form').addEventListener('submit', async event => {
    event.preventDefault();
    const endpoint = authMode === 'register' ? 'auth/register.php' : 'auth/login.php';
    const payload = { email: document.querySelector('#auth-email').value, password: document.querySelector('#auth-password').value };
    if (authMode === 'register') payload.display_name = document.querySelector('#auth-display-name').value;
    try {
      const result = await api(endpoint, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
      csrfToken = result.csrf_token;
      navigate('home');
      await initializeLiveSession();
    } catch (error) { showToast(error.message || 'Authentication failed.'); }
  });

  document.querySelector('#sign-out').addEventListener('click', async () => {
    try { await api('auth/logout.php', { method: 'POST' }); csrfToken = ''; resetAccountContext(null); navigate('auth'); }
    catch (error) { showToast(error.message || 'Sign out failed.'); }
  });

  if ('serviceWorker' in navigator && location.protocol !== 'file:') {
    navigator.serviceWorker.register('service-worker.js').then(registration => registration.update()).catch(() => {});
  }
})();
