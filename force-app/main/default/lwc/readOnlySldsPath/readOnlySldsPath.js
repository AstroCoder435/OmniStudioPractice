import { LightningElement, api, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';

export default class ReadOnlySldsPath extends LightningElement {
    @api record;        // FlexCard automatically injects the active record object here!
    @api currentStatus; // Still works if passed manually
    @api objectApiName = 'Case';
    @api fieldApiName = 'Status';

    picklistValues = [];

    @wire(getObjectInfo, { objectApiName: '$objectApiName' })
    objectInfo;

    get defaultRecordTypeId() {
        return this.objectInfo?.data?.defaultRecordTypeId;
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
        if (this.currentStatus) {
            return this.currentStatus;
        }
        if (!this.record) {
            return null;
        }
        // Check if nested inside a Data Mapper Extract Path array (e.g., CaseData[0].Status or IntakeFormSection[0].Status__c)
        for (const key of Object.keys(this.record)) {
            const val = this.record[key];
            if (Array.isArray(val) && val.length > 0 && typeof val[0] === 'object') {
                if (val[0].Status) return val[0].Status;
                if (val[0].Status__c) return val[0].Status__c;
            }
        }
        return this.record.Status || this.record.Status__c || null;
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
