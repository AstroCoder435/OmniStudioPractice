import { LightningElement, api, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

export default class ReadOnlySldsPath extends LightningElement {
    @api recordId;
    @api objectApiName; //this is now being passed via the flexcard
    @api fieldApiName; //this is now being passed via the flexcard

    picklistValues = [];

    connectedCallback() {
        console.log('hello mate 2 testing>>> ' + this.recordId);
    }
    get recordField() {
        return this.objectApiName && this.fieldApiName
            ? `${this.objectApiName}.${this.fieldApiName}`
            : null;
    }

    get fieldsToFetch() {
        return this.recordField ? [this.recordField] : [];
    }

    @wire(getRecord, { recordId: '$recordId', fields: '$fieldsToFetch' })
    wiredRecord;

    @wire(getObjectInfo, { objectApiName: '$objectApiName' })
    objectInfo;

    get defaultRecordTypeId() {
        return this.wiredRecord?.data?.recordTypeId || this.objectInfo?.data?.defaultRecordTypeId;
    }

    get fieldReference() {
        return {
            objectApiName: this.objectApiName,
            fieldApiName: this.fieldApiName
        };
    }

    @wire(getPicklistValues, {
        recordTypeId: '$defaultRecordTypeId',
        fieldApiName: '$fieldReference'
    })
    wiredStatusPicklist({ data }) {
        if (data) {
            this.picklistValues = data.values;
        }
    }

    get effectiveStatus() {
        if (this.wiredRecord?.data && this.recordField) {
            return getFieldValue(this.wiredRecord.data, this.recordField) || null;
        }
        return null;
    }

    get computedSteps() {
        if (!this.picklistValues.length) {
            return [];
        }

        const activeStatus = this.effectiveStatus;
        const currentIndex = this.picklistValues.findIndex(
            item => item.value === activeStatus || item.label === activeStatus
        );

        return this.picklistValues.map((item, index) => {
            let statusClass = 'slds-is-incomplete';
            let isCurrent = 'false';

            if (currentIndex !== -1) {
                if (index < currentIndex) {
                    statusClass = 'slds-is-complete';
                } else if (index === currentIndex) {
                    statusClass = 'slds-is-current slds-is-active';
                    isCurrent = 'true';
                }
            }

            return {
                label: item.label,
                value: item.value,
                isCurrent,
                cssClass: `slds-path__item ${statusClass}`
            };
        });
    }
}