import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { CurrentPageReference } from 'lightning/navigation';
import getDeleteContext from '@salesforce/apex/AppFormSafeDeleteController.getDeleteContext';
import deleteApplicationForms from '@salesforce/apex/AppFormSafeDeleteController.deleteApplicationForms';

export default class PsDeleteApplicationFormSafely extends LightningElement {
    _recordId;
    _contextLoaded = false;

    @track options = [];
    @track selectedIds = [];
    @track contextType;
    @track message;

    loading = true;
    saving = false;

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        if (value && !this._contextLoaded) {
            this.loadContext();
        }
    }

    connectedCallback() {
        if(this.recordId) {
            this.loadContext();
            return;
        }
        if (!this.recordId) {
            this.loading = false;
            this.message = 'Loading record context...';
        }
    }

    @wire(CurrentPageReference)
    handlePageReference(pageRef) {
        if (this.recordId || !pageRef) {
            return;
        }
        const fallbackRecordId =
            pageRef?.state?.recordId ||
            pageRef?.attributes?.recordId ||
            pageRef?.state?.c__recordId;

        if (fallbackRecordId) {
            this.recordId = fallbackRecordId;
            if(!this._contextLoaded) {
                this.loadContext();
            }
        }
    }

    async loadContext() {
        if (!this.recordId) {
            this.message = 'Loading record context...';
            this.loading = false;
            return;
        }
        this.loading = true;
        this.message = null;
        try {
            const response = await getDeleteContext({ contextRecordId: this.recordId });
            this._contextLoaded = true;
            this.contextType = response?.contextType;

            const forms = response?.forms || [];
            this.options = forms.map((row) => ({
                label: `${row.name} (${row.recordType})`,
                value: row.formId,
                description: row.subtitle
            }));

            this.selectedIds = this.contextType === 'ApplicationForm'
                ? this.options.map((opt) => opt.value)
                : [];
            this.message = response?.message;
        }
        catch (error) {
            this.message = this.normalizeError(error);
        } finally {
            this.loading = false;
        }
    }

    get isAccountContext() {return this.contextType === 'Account';}

    get hasOptions() {
        return this.options.length > 0;
    }

    get isDeleteDisabled() {
        return this.loading || this.saving || this.selectedIds.length === 0;
    }

    get helperText() {
        if (this.isAccountContext) {
            return 'Select one or more Application Forms to delete safely.';
        }
        return 'This action safely deletes the current Application Form.';
    }

    handleSelectionChange(event) {
        this.selectedIds = event.detail.value || [];
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    async handleDelete() {
        this.saving = true;
        try {
            const result = await deleteApplicationForms({ applicationFormIds: this.selectedIds });
            const blockedMessages = result?.blockedMessages || [];

            if (result.deletedCount > 0 && result.blockedCount === 0) {
                this.toast('Safe delete completed', `${result.deletedCount} form(s) deleted.`, 'success');
            } else if (result.deletedCount > 0 && result.blockedCount > 0) {
                this.toast(
                    'Safe delete partially completed',
                    `${result.deletedCount} deleted, ${result.blockedCount} blocked. ${blockedMessages.join(' | ')}`,
                    'warning'
                );
            } else {
                this.toast(
                    'Safe delete blocked',
                    blockedMessages.join(' | ') || 'No records were deleted.',
                    'error'
                );
            }
            this.dispatchEvent(new CloseActionScreenEvent());
        } catch (error) {
            this.toast('Safe delete failed', this.normalizeError(error), 'error');
        } finally {
            this.saving = false;
        }
    }

    toast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    normalizeError(error) {
        if (error?.body?.message) {
            return error.body.message;
        }
        if (Array.isArray(error?.body) && error.body.length > 0) {
            return error.body.map((item) => item.message).join(' | ');
        }
        return error?.message || 'Unexpected error';
    }
}
