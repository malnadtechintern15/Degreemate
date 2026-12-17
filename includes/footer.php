<?php
/**
 * DegreeMate - Shared Footer & Global Delete Confirmation Modal
 */
declare(strict_types=1);
$extraScripts = $extraScripts ?? '';
?>
    </main>

    <footer class="px-4 py-3 bg-white border-top text-muted small d-flex flex-wrap justify-content-between align-items-center gap-2">
        <span>&copy; <?= date('Y') ?> <strong>DegreeMate</strong> &ndash; Study Materials Hub. All rights reserved.</span>
        <span>Academic Content &amp; Student Management System</span>
    </footer>
</div><!-- /.dm-main -->
</div><!-- /.dm-wrapper -->

<!-- Global Delete Confirmation Modal -->
<div class="modal fade" id="globalDeleteModal" tabindex="-1" aria-labelledby="globalDeleteModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header bg-danger-subtle border-0">
                <h5 class="modal-title text-danger fw-bold" id="globalDeleteModalLabel">
                    <i class="bi bi-trash3-fill me-2"></i>Confirm Deletion
                </h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form method="POST" id="globalDeleteForm" action="">
                <?= csrfField() ?>
                <input type="hidden" name="action" id="globalDeleteAction" value="delete">
                <input type="hidden" name="id" id="globalDeleteId" value="">
                <div class="modal-body py-4">
                    <p class="mb-1">Are you sure you want to delete <strong id="globalDeleteLabel" class="text-dark">this item</strong>?</p>
                    <p class="small text-muted mb-0">This action cannot be undone and may remove linked records or stored files.</p>
                </div>
                <div class="modal-footer border-0 bg-light">
                    <button type="button" class="btn btn-dm-outline btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-danger btn-sm px-3 fw-semibold">
                        <i class="bi bi-trash me-1"></i>Yes, Delete
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="assets/js/admin.js"></script>
<?= $extraScripts ?>
</body>
</html>

