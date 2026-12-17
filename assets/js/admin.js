/**
 * DegreeMate - Admin Panel Client Helpers
 */
document.addEventListener('DOMContentLoaded', () => {
    // 1. Sidebar Toggle (Mobile & Desktop)
    const toggleBtn = document.getElementById('sidebarToggleBtn');
    const backdrop = document.getElementById('sidebarBackdrop');

    if (toggleBtn) {
        toggleBtn.addEventListener('click', () => {
            if (window.innerWidth < 992) {
                document.body.classList.toggle('dm-sidebar-open');
            } else {
                document.body.classList.toggle('dm-sidebar-collapsed');
            }
        });
    }

    if (backdrop) {
        backdrop.addEventListener('click', () => {
            document.body.classList.remove('dm-sidebar-open');
        });
    }

    // 2. Auto-dismiss flash alerts after 5 seconds
    document.querySelectorAll('.dm-auto-dismiss').forEach((alertEl) => {
        setTimeout(() => {
            if (typeof bootstrap !== 'undefined' && bootstrap.Alert) {
                const bsAlert = bootstrap.Alert.getOrCreateInstance(alertEl);
                bsAlert.close();
            }
        }, 5000);
    });

    // 3. Password visibility toggle
    document.querySelectorAll('[data-toggle-password]').forEach((btn) => {
        btn.addEventListener('click', () => {
            const targetId = btn.getAttribute('data-toggle-password');
            const input = document.getElementById(targetId);
            if (!input) return;
            const icon = btn.querySelector('i');
            if (input.type === 'password') {
                input.type = 'text';
                if (icon) icon.className = 'bi bi-eye-slash';
            } else {
                input.type = 'password';
                if (icon) icon.className = 'bi bi-eye';
            }
        });
    });

    // 4. Delete confirmation modal handler
    const deleteModalEl = document.getElementById('globalDeleteModal');
    if (deleteModalEl && typeof bootstrap !== 'undefined') {
        const deleteModal = new bootstrap.Modal(deleteModalEl);
        const deleteForm = document.getElementById('globalDeleteForm');
        const deleteItemId = document.getElementById('globalDeleteId');
        const deleteAction = document.getElementById('globalDeleteAction');
        const deleteLabel = document.getElementById('globalDeleteLabel');

        document.querySelectorAll('[data-delete-trigger]').forEach((btn) => {
            btn.addEventListener('click', () => {
                const id = btn.getAttribute('data-id') || '';
                const label = btn.getAttribute('data-label') || 'this item';
                const actionUrl = btn.getAttribute('data-url') || window.location.pathname;
                const actionName = btn.getAttribute('data-action') || 'delete';

                if (deleteForm) deleteForm.setAttribute('action', actionUrl);
                if (deleteItemId) deleteItemId.value = id;
                if (deleteAction) deleteAction.value = actionName;
                if (deleteLabel) deleteLabel.textContent = label;
                deleteModal.show();
            });
        });
    }

    // 5. Dependent Course -> Semester -> Subject Dropdowns
    async function fetchOptions(url) {
        const res = await fetch(url, { headers: { 'X-Requested-With': 'XMLHttpRequest' } });
        if (!res.ok) throw new Error('Failed to load options');
        return res.json();
    }

    window.loadSemestersForCourse = async function (courseId, semesterSelect, selectedSemesterId = '', placeholder = '-- Select Semester --') {
        if (!semesterSelect) return;
        semesterSelect.innerHTML = `<option value="">${placeholder}</option>`;
        if (!courseId) return;

        try {
            const data = await fetchOptions(`api/ajax_options.php?action=semesters&course_id=${encodeURIComponent(courseId)}`);
            if (Array.isArray(data.items)) {
                data.items.forEach((item) => {
                    const opt = document.createElement('option');
                    opt.value = item.id;
                    opt.textContent = item.semester_name;
                    if (String(selectedSemesterId) === String(item.id)) {
                        opt.selected = true;
                    }
                    semesterSelect.appendChild(opt);
                });
            }
        } catch (err) {
            console.error(err);
        }
    };

    window.loadSubjectsForSemester = async function (courseId, semesterId, subjectSelect, selectedSubjectId = '', placeholder = '-- Select Subject --') {
        if (!subjectSelect) return;
        subjectSelect.innerHTML = `<option value="">${placeholder}</option>`;
        if (!courseId || !semesterId) return;

        try {
            const url = `api/ajax_options.php?action=subjects&course_id=${encodeURIComponent(courseId)}&semester_id=${encodeURIComponent(semesterId)}`;
            const data = await fetchOptions(url);
            if (Array.isArray(data.items)) {
                data.items.forEach((item) => {
                    const opt = document.createElement('option');
                    opt.value = item.id;
                    opt.textContent = `${item.subject_code} - ${item.subject_name}`;
                    if (String(selectedSubjectId) === String(item.id)) {
                        opt.selected = true;
                    }
                    subjectSelect.appendChild(opt);
                });
            }
        } catch (err) {
            console.error(err);
        }
    };

    window.loadBookmarkItems = async function (itemType, itemSelect, selectedItemId = '') {
        if (!itemSelect) return;
        itemSelect.innerHTML = '<option value="">-- Select Item --</option>';
        if (!itemType) return;

        try {
            const data = await fetchOptions(`api/ajax_options.php?action=bookmark_items&item_type=${encodeURIComponent(itemType)}`);
            if (Array.isArray(data.items)) {
                data.items.forEach((item) => {
                    const opt = document.createElement('option');
                    opt.value = item.id;
                    opt.textContent = item.label;
                    if (String(selectedItemId) === String(item.id)) {
                        opt.selected = true;
                    }
                    itemSelect.appendChild(opt);
                });
            }
        } catch (err) {
            console.error(err);
        }
    };

    document.querySelectorAll('[data-course-select]').forEach((courseSelect) => {
        courseSelect.addEventListener('change', async () => {
            const semSelector = courseSelect.getAttribute('data-semester-target');
            const subSelector = courseSelect.getAttribute('data-subject-target');
            const semPlaceholder = courseSelect.getAttribute('data-semester-placeholder') || '-- Select Semester --';
            const subPlaceholder = courseSelect.getAttribute('data-subject-placeholder') || '-- Select Subject --';
            const semEl = semSelector ? document.querySelector(semSelector) : null;
            const subEl = subSelector ? document.querySelector(subSelector) : null;

            await window.loadSemestersForCourse(courseSelect.value, semEl, '', semPlaceholder);
            if (subEl) {
                subEl.innerHTML = `<option value="">${subPlaceholder}</option>`;
            }
        });
    });

    document.querySelectorAll('[data-semester-select]').forEach((semSelect) => {
        semSelect.addEventListener('change', async () => {
            const courseSelector = semSelect.getAttribute('data-course-source');
            const subSelector = semSelect.getAttribute('data-subject-target');
            const subPlaceholder = semSelect.getAttribute('data-subject-placeholder') || '-- Select Subject --';
            const courseEl = courseSelector ? document.querySelector(courseSelector) : null;
            const subEl = subSelector ? document.querySelector(subSelector) : null;

            if (courseEl && subEl) {
                await window.loadSubjectsForSemester(courseEl.value, semSelect.value, subEl, '', subPlaceholder);
            }
        });
    });
});

