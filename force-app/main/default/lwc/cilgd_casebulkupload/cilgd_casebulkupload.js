import { LightningElement, wire, track } from 'lwc';
import getRecordType from '@salesforce/apex/CreateCaseController.getCaseRecordType';
import getCustomMetadataFields from '@salesforce/apex/Cilgd_CaseCreationBulkUpload.getCustomMetadataFields';
import getPicklistValues from '@salesforce/apex/Cilgd_CaseCreationBulkUpload.getPicklistValues';
import getDependentPicklistValuesByRecordType from '@salesforce/apex/Cilgd_CaseCreationBulkUpload.getDependentPicklistValuesByRecordType';
import createCases from '@salesforce/apex/Cilgd_CaseCreationBulkUpload.createCases';
// CASE_OBJECT is not used, can be removed
// import CASE_OBJECT from '@salesforce/schema/Case';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import indexTemplateLink from "@salesforce/label/c.Case_Template";
import droneTemplateLink from "@salesforce/label/c.Drone_Template";
import nutriclinictemplateLink from "@salesforce/label/c.NutriClinic_Template";
import './cilgd_casebulkupload.css';

export default class Cilgd_casebulkupload extends NavigationMixin(LightningElement) {
    recordTypesOptions = [];
    selectedRecordTypes;
    selectedRecordTypeName;
    recordTypeMap = {};

    isStep1 = true;
    isStep2 = false;

    // This will be the master template for fields
    masterOrganizedFields = [];
    allFieldsFlat = []; // Keep this if used elsewhere, otherwise review its necessity

    @track rows = []; // Each row will have its own 'columns' property with fields
    rowIdCounter = 0;

    isLoaded = false;
    showUpload = false;
    error = null; // Initialized to null
    @track institutionalContractDisabled = true;

    matchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'Phone' }],
    };

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['Phone'],
    };

    contractMatchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'Account__r.Name' }],
    };

    contractDisplayInfo = {
        primaryField: 'Name',
        additionalFields: ['Account__r.Name'],
    };

    filter = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'eq',
                value: 'Farmer_Accounts', // Make sure this is the correct DeveloperName
            }
        ]
    };

    institutionalFilter = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'eq',
                value: 'Institutional_accounts', // Make sure this is the correct DeveloperName
            }
        ]
    };

    connectedCallback() {
        this.fetchRecordTypes();
    }

    fetchRecordTypes() {
        getRecordType()
            .then((result) => {
                const excludedNames = ['The Asset Issue', 'The NutriConnect Complaint and Query', 'Satellite Monitoring', 'Gromor Crop Advisory'];
                this.recordTypesOptions = result
                    .filter(recordType => !excludedNames.includes(recordType.Name))
                    .map(recordType => {
                        this.recordTypeMap[recordType.Id] = recordType.Name;
                        return {
                            label: recordType.Name,
                            value: recordType.Id
                        };
                    });
                if (this.recordTypesOptions.length === 0) {
                    this.showToast('Error', 'No valid record types to display.', 'error');
                }
                console.error(' this.recordTypesOptions ', this.recordTypesOptions);
            })
            .catch((error) => {
                console.error('Error fetching record types: ', JSON.stringify(error));
                this.showToast('Error', 'Failed to fetch case record types.', 'error');
            });
    }

    handleRecordTypes(event) {
        this.selectedRecordTypes = event.detail.value;
        this.selectedRecordTypeName = this.recordTypeMap[this.selectedRecordTypes];
    }

    async handleNextClick() {
        if (!this.selectedRecordTypes) {
            this.showToast('Error', 'Select Any One Type of the Service Request', 'error');
            return;
        }

        this.isLoaded = true;
        this.selectedRecordTypeName = this.recordTypeMap[this.selectedRecordTypes];
        this.rows = [];
        this.rowIdCounter = 0;
        await this.fetchCustomMetadataFields(this.selectedRecordTypes);
        console.log('Selected Record Type ID in handleNextClick:', this.selectedRecordTypes); // Added for verification
        console.log('Selected Record Type Name in handleNextClick:', this.selectedRecordTypeName); // Corrected typo & verify
    }

    async fetchCustomMetadataFields(recordTypeId) {
        try {
            const result = await getCustomMetadataFields({ recordTypeId: recordTypeId });
            await this.processCustomMetadataFields(result);

            this.addRow();

            this.isStep1 = false;
            this.isStep2 = true;
        } catch (error) {
            console.error('Error fetching/processing custom metadata fields: ', JSON.stringify(error));
            this.showToast('Error', 'Failed to fetch field configuration.', 'error');
        } finally {
            this.isLoaded = false;
        }
    }

    async processCustomMetadataFields(customMetadataFieldsResult) {
        const fieldsByColumn = {};
        this.allFieldsFlat = [];

        const picklistPromises = [];

        customMetadataFieldsResult.forEach((field) => {
            const columnNumber = field.Column_Number__c || 0;
            if (!fieldsByColumn[columnNumber]) {
                fieldsByColumn[columnNumber] = [];
            }

            const fieldType = field.Type__c ? field.Type__c.toLowerCase() : 'text';
            const objectApiName = field.Object_API_Name__c || 'Case';
            const fieldApiName = field.Field_Api_Name__c;

            const processedField = {
                key: `field-${columnNumber}-${fieldApiName}`,
                label: field.Label,
                fieldApiName,
                helpText: field.Help_Text__c || '',
                type: fieldType,
                isText: fieldType === 'text',
                isDate: fieldType === 'date',
                isPicklist: fieldType === 'picklist',
                isLookup: fieldType === 'look up',
                isNumber: fieldType === 'number',
                isTextAreaLong: fieldType === 'text long area',
                objectApiName,
                picklistOptions: [],
                controllingField: field.Controlling_Field__c,
                dependentField: field.Dependent_Field__c,
                isServiceRequestType: field.Label === 'Service Request Type',
                isServiceType: field.Label === 'Service Type',
                isServiceSubType: field.Label === 'Service Sub Type',
                isAccount: (field.Label === 'Select Farmer Account' || field.Label === 'Select Institutional Account'),
                isInstitutionalContract: field.Label === 'Institutional Contract',
                isInstitutionalAccount: field.Label === 'Select Institutional Account',
                isConcern: field.Label === 'Concern',
                // isIrrigationFacility: field.Label === 'Irrigation Facility',
                // isIrrigationMethod: field.Label === 'Irrigation Method',
                // isKSource: field.Label === 'K Source',
                // isDateOfSowing: field.Label === 'Date Of Sowing',
                // isCrop: field.Label === 'Crop',
                isDisabled: true,
                // isRequired:false,
            };

            if (processedField.fieldApiName === 'Service_Request_Type__c') {
                switch (this.selectedRecordTypeName) {
                    case 'Drone Service':
                        processedField.picklistOptions = [{ label: 'Drone Services', value: 'Drone Services' }];
                        break;
                    case 'Gromor Crop Advisory':
                        processedField.picklistOptions = [{ label: 'Crop Advisory Services', value: 'Crop Advisory Services' }];
                        break;
                    case 'NutriClinic Service':
                        processedField.picklistOptions = [{ label: 'NutriClinic Services', value: 'NutriClinic Services' }];
                        break;
                    case 'Satellite Monitoring':
                        processedField.picklistOptions = [{ label: 'Satellite Monitoring Services', value: 'Satellite Monitoring Services' }];
                        break;
                    default:
                        processedField.picklistOptions = [];
                }
            }

            fieldsByColumn[columnNumber].push(processedField);
            this.allFieldsFlat.push(processedField);

            if (processedField.isPicklist) {
                if (processedField.fieldApiName === 'Service_Type__c') {
                    let controllingValueForServiceType;
                    if (this.selectedRecordTypeName === 'NutriClinic Service') {
                        controllingValueForServiceType = 'NutriClinic Services';
                    } else if (this.selectedRecordTypeName === 'Drone Service') {
                        controllingValueForServiceType = 'Drone Services';
                    }
                    if (controllingValueForServiceType) {
                        picklistPromises.push(
                            this.fetchDependentOptionsAndUpdateField(processedField, controllingValueForServiceType)
                        );
                    }
                } else if (processedField.fieldApiName !== 'Service_Request_Type__c' &&
                    processedField.fieldApiName !== 'Service_Sub_Type__c') {
                    picklistPromises.push(this.fetchPicklistValuesForField(processedField));
                }
            }
        });

        await Promise.all(picklistPromises);

        this.masterOrganizedFields = Object.keys(fieldsByColumn)
            .map(colNum => ({ columnNumber: colNum, fields: fieldsByColumn[colNum], key: `col-${colNum}` }))
            .sort((a, b) => parseInt(a.columnNumber) - parseInt(b.columnNumber));
    }

    async fetchPicklistValuesForField(fieldToUpdate) {
        try {
            const result = await getPicklistValues({ objectApiName: fieldToUpdate.objectApiName, fieldApiName: fieldToUpdate.fieldApiName });
            if (Array.isArray(result)) {
                fieldToUpdate.picklistOptions = result.map(item => ({
                    label: item.label || item,
                    value: item.value || item
                }));
            }
        } catch (error) {
            console.error(`Failed to fetch picklist for ${fieldToUpdate.fieldApiName}:`, error);
            fieldToUpdate.picklistOptions = [];
        }
    }

    async fetchDependentOptionsAndUpdateField(fieldToUpdate, controllingValue) {
        try {
            const result = await getDependentPicklistValuesByRecordType({
                recordTypeLabel: this.selectedRecordTypeName,
                selectedControllingValue: controllingValue
            });
            if (Array.isArray(result)) {
                fieldToUpdate.picklistOptions = result.map(item => ({
                    label: item.label || item,
                    value: item.value || item
                }));
            }
        } catch (error) {
            console.error(`Failed to fetch dependent picklist for ${fieldToUpdate.fieldApiName} based on ${controllingValue}:`, error);
            fieldToUpdate.picklistOptions = [];
        }
    }

    async updateDependentPicklistForRow(controllingValue, dependentFieldApiName, rowId) {
        const targetRow = this.rows.find(r => r.id === rowId);
        if (!targetRow) return;

        let dependentFieldInRow = null;
        targetRow.columns.forEach(column => {
            const found = column.fields.find(f => f.fieldApiName === dependentFieldApiName);
            if (found) dependentFieldInRow = found;
        });

        if (!dependentFieldInRow) return;

        if (!controllingValue) {
            dependentFieldInRow.picklistOptions = [];
            this.clearComboboxValue(rowId, dependentFieldApiName);
            this.rows = [...this.rows];
            return;
        }

        this.isLoaded = true;
        try {
            const result = await getDependentPicklistValuesByRecordType({
                recordTypeLabel: this.selectedRecordTypeName,
                selectedControllingValue: controllingValue
            });

            if (Array.isArray(result)) {
                dependentFieldInRow.picklistOptions = result.map(item => ({
                    label: item.label || item,
                    value: item.value || item
                }));
            } else {
                dependentFieldInRow.picklistOptions = [];
            }
            this.clearComboboxValue(rowId, dependentFieldApiName);

        } catch (error) {
            console.error(`Error fetching dependent picklist for ${dependentFieldApiName} in row ${rowId}:`, JSON.stringify(error));
            dependentFieldInRow.picklistOptions = [];
            this.showToast('Error', `Could not load options for ${dependentFieldInRow.label}.`, 'error');
        } finally {
            this.rows = [...this.rows];
            this.isLoaded = false;
        }
    }

    clearComboboxValue(rowId, fieldApiName) {
        const combobox = this.template.querySelector(`lightning-combobox[data-rowid="${rowId}"][data-fieldapi="${fieldApiName}"]`);
        if (combobox) {
            combobox.value = null;
        }
    }

    addRow() {
        const newRowId = ++this.rowIdCounter;
        const newRowColumns = JSON.parse(JSON.stringify(this.masterOrganizedFields));

        newRowColumns.forEach(col => {
            col.fields.forEach(field => {
                field.key = `row-${newRowId}-col-${col.columnNumber}-field-${field.fieldApiName}`;
                // Initialize default values for this specific row if needed
                // Example:
                // if (field.fieldApiName === 'Service_Request_Type__c' && field.picklistOptions.length > 0) {
                // field.value = field.picklistOptions[0].value;
                // }
            });
        });

        const newRow = {
            id: newRowId,
            isFirst: this.rows.length === 0,
            columns: newRowColumns
        };
        this.rows = [...this.rows, newRow];
    }

    handleDeleteRow(event) {
        const idToDelete = parseInt(event.currentTarget.dataset.id, 10);
        this.rows = this.rows.filter(row => row.id !== idToDelete);
    }

    handleFieldChange(event) {
        const fieldApiName = event.target.dataset.fieldapi;
        const rowId = parseInt(event.target.dataset.rowid, 10);
        let selectedValue;
        let fieldWasUpdatedInDataModel = false;

        if (event.target.tagName === 'LIGHTNING-RECORD-PICKER') {
            selectedValue = event.detail.recordId;
            console.log(`LWC Event: Record Picker changed [Field: ${fieldApiName}, Row: ${rowId}]. New Record ID: `, selectedValue);
        } else {
            selectedValue = event.detail.value;
            console.log(`LWC Event: Input changed [Field: ${fieldApiName}, Row: ${rowId}]. New Value: `, selectedValue);
        }

        const targetRow = this.rows.find(r => r.id === rowId);

        if (targetRow) {
            let targetField;
            if (event.target.tagName === 'LIGHTNING-RECORD-PICKER') {
                targetField = targetRow.columns.flatMap(col => col.fields).find(
                    f => f.fieldApiName === fieldApiName ||
                        (fieldApiName === 'AccountId' && f.isAccount) ||
                        (fieldApiName === 'Institutional_Contract__c' && f.isInstitutionalContract) ||
                        (fieldApiName === 'Institutional_Account__c' && f.isInstitutionalAccount)
                );
            } else {
                targetField = targetRow.columns.flatMap(col => col.fields).find(f => f.fieldApiName === fieldApiName);
            }
            console.log('FIELD NAME ' + JSON.stringify(targetField) +  'SELECTED VALUE ' + selectedValue)
            if (targetField) {
                if (targetField.value !== selectedValue) {
                    targetField.value = selectedValue;
                    fieldWasUpdatedInDataModel = true;
                    console.log(`LWC Data: Updated this.rows for Row ${rowId}, Field ${fieldApiName} to:`, selectedValue);
                }
            } else {
                console.warn(`LWC Warning: Field object not found in this.rows. Field API: ${fieldApiName}, Row ID: ${rowId}. Data model not updated.`);
            }
        } else {
            console.warn(`LWC Warning: Target row not found in this.rows. Row ID: ${rowId}. Data model not updated.`);
        }
        // console.log('FIELD NAME ', targetField, 'SELECTED VALUE ', selectedValue)

        if (fieldWasUpdatedInDataModel) {
            this.rows = [...this.rows];
        }

        if (fieldApiName === 'Case_Type__c') {
            const institutionalContractPicker = this.template.querySelector(
                `lightning-record-picker[data-fieldapi="Institutional_Contract__c"][data-rowid="${rowId}"]`
            );
            const institutionalAccountPicker = this.template.querySelector(
                `lightning-record-picker[data-fieldapi="Institutional_Account__c"][data-rowid="${rowId}"]`
            );
            if (institutionalAccountPicker) {
                institutionalAccountPicker.disabled = (selectedValue !== 'Institutional Order');
            }
            if (institutionalContractPicker) {
                institutionalContractPicker.disabled = (selectedValue !== 'Institutional Order');
            } else if (selectedValue === 'Institutional Order') {
                console.warn(`LWC Warning: Institutional_Contract__c picker not found for row ${rowId} to update 'disabled' state.`);
            }
        }
        ///


        if (fieldApiName === 'Service_Type__c') {
            const concernPicker = this.template.querySelector(
                `lightning-combobox[data-fieldapi="Concern__c"][data-rowid="${rowId}"]`
            );
            if (concernPicker) {
                concernPicker.disabled = (selectedValue !== 'Request Field Visit');
            } else if (selectedValue === 'Request Field Visit') {
                console.warn(`LWC Warning: Concern__c combobox not found for row ${rowId} to update 'disabled' state.`);
            }
        }


        ///


        if (fieldApiName === 'Service_Type__c') {
            this.updateDependentPicklistForRow(selectedValue, 'Service_Sub_Type__c', rowId);
        }

        if (fieldApiName === 'Date_of_Sowing__c' || fieldApiName === 'Date_of_Spray__c') {
            const dateInputComponent = event.target;
            if (selectedValue && typeof selectedValue === 'string' && selectedValue.trim() !== '') {
                const selectedDate = new Date(selectedValue);
                if (!isNaN(selectedDate.getTime())) {
                    const today = new Date();
                    today.setHours(0, 0, 0, 0);

                    if (selectedDate < today) {
                        dateInputComponent.setCustomValidity('Date cannot be in the past. Please select today or a future date.');
                    } else {
                        dateInputComponent.setCustomValidity('');
                    }
                } else {
                    dateInputComponent.setCustomValidity('Invalid date format.');
                }
            } else {
                dateInputComponent.setCustomValidity('');
            }
            dateInputComponent.reportValidity();
        }
    }

    handleBackClick() {
        this.isStep1 = true;
        this.isStep2 = false;
        this.rows = [];
        this.rowIdCounter = 0;
        this.masterOrganizedFields = [];
    }
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Case',
                actionName: 'list'
            },
            state: {
                filterName: 'Recent'
            }
        });
    }

    handleSave() {
    this.isLoaded = true;

    // Collect data from all rows
    const inputRows = [];
    const inputs = this.template.querySelectorAll(
        'lightning-input, lightning-textarea, lightning-combobox, lightning-record-picker'
    );

    // First pass: Validate all dates
    let hasInvalidDates = false;
    inputs.forEach(input => {
        const fieldApiName = input.dataset.fieldapi;
        const value = input.value;

        if ((fieldApiName === 'Date_of_Sowing__c' || fieldApiName === 'Date_of_Spray__c') && value) {
            const selectedDate = new Date(value);
            const today = new Date();
            today.setHours(0, 0, 0, 0);

            if (selectedDate < today) {
                hasInvalidDates = true;
                input.setCustomValidity('Date cannot be in the past. Please select today or a future date.');
                input.reportValidity();
            } else {
                input.setCustomValidity('');
                input.reportValidity();
            }
        }
    });

    if (hasInvalidDates) {
        this.showToast('Error', 'Cannot save with past dates. Please correct the dates and try again.', 'error');
        this.isLoaded = false;
        return;
    }

    // Organize inputs by row
    const inputsByRow = {};
    inputs.forEach(input => {
        const rowId = parseInt(input.dataset.rowid, 10);
        if (!inputsByRow[rowId]) {
            inputsByRow[rowId] = [];
        }
        inputsByRow[rowId].push(input);
    });

    // Define mandatory fields per record type
    const mandatoryFields = {
        'Drone Service': [
            'AccountId',
            'Service_Request_Type__c',
            'Service_Type__c',
            'No_Of_Acres__c',
            'Select_Crop__c',
            'Date_of_Spray__c',
            'Postal_Code__c',
            'District__c',
            'City__c',
            'State__c'
        ],
        'NutriClinic Service': [
            'AccountId',
            'Service_Request_Type__c',
            'Service_Type__c',
            'Case_District__c',
            'Case_State__c'
        ]
    };

    // Validate mandatory fields for each row
    let isValidationFailed = false;
    Object.keys(inputsByRow).forEach(rowId => {
        const rowData = {
            rowId: parseInt(rowId, 10),
            data: {}
        };

        const currentMandatoryFields = mandatoryFields[this.selectedRecordTypeName] || [];

        inputsByRow[rowId].forEach(input => {
            const fieldApiName = input.dataset.fieldapi;

            let value;
            if (input.tagName.toLowerCase() === 'lightning-record-picker' && typeof input.getSelection === 'function') {
                const selection = input.getSelection();
                value = selection && selection.length > 0 ? selection[0].id : null;
            } else {
                value = input.value;
            }

            rowData.data[fieldApiName] = value;

            const isSoilTest = rowData.data['Service_Type__c'] === 'Soil Test';
            const soilTestRequiredFields = [
                'Irrigation_Facility__c',
                'Irrigation_Method__c',
                'Date_of_Sowing__c',
                'K_Source__c',
                'No_Of_Acres__c',
                'Select_Crop__c'
            ];

            const isRequestFieldVisit = rowData.data['Service_Type__c'] === 'Request Field Visit';
            const requestFieldVisitFields = ['Concern__c'];
            const isDroneWithProducts = rowData.data['Service_Type__c'] === 'Drone Service With Products'

            if (currentMandatoryFields.includes(fieldApiName) && !value) {
                isValidationFailed = true;
                input.setCustomValidity(`This field is required for ${this.selectedRecordTypeName}`);
            } else if (isSoilTest && soilTestRequiredFields.includes(fieldApiName) && !value) {
                isValidationFailed = true;
                input.setCustomValidity(`This field is required when Service Type is 'Soil Test'`);
            } else if (isRequestFieldVisit && requestFieldVisitFields.includes(fieldApiName) && !value) {
                isValidationFailed = true;
                input.setCustomValidity(`This field is required when Service Type is 'Request Field Visit'`);
            } 
            else if (isDroneWithProducts && fieldApiName === 'Service_Sub_Type__c' && !value) {
                isValidationFailed = true;
                input.setCustomValidity(
                    `Service Sub Type is required when Service Service Type is 'Drone Service With Products'.`
                );
            } else {
                input.setCustomValidity('');
            }

            input.reportValidity();
        });

        console.log(`For Row ID ${rowId}, data BEFORE RecordTypeId assignment:`, JSON.parse(JSON.stringify(rowData.data)));
        console.log(`For Row ID ${rowId}, this.selectedRecordTypes IS:`, this.selectedRecordTypes);

        if (!rowData.data.RecordTypeId || String(rowData.data.RecordTypeId).trim() === '') {
            rowData.data.RecordTypeId = this.selectedRecordTypes;
            console.log(`For Row ID ${rowId}, SETTING RecordTypeId to:`, rowData.data.RecordTypeId);
        } else {
            console.log(`For Row ID ${rowId}, USING existing RecordTypeId from field:`, rowData.data.RecordTypeId);
        }

        if (!rowData.data.RecordTypeId) {
            console.error(`CRITICAL WARNING for Row ID ${rowId}: RecordTypeId is STILL UNDEFINED before pushing to inputRows. this.selectedRecordTypes: ${this.selectedRecordTypes}`);
        }

        inputRows.push(rowData);
    });

    if (isValidationFailed) {
        this.showToast('Error', 'Please fill all mandatory fields.', 'error');
        this.isLoaded = false;
        return;
    }

    if (inputRows.length === 0) {
        this.showToast('Error', 'No data to submit', 'error');
        this.isLoaded = false;
        return;
    }

    this.rowToInsert = inputRows;
    console.log('Payload being sent to Apex createCases:', JSON.stringify(inputRows));
    createCases({
        jsonInput: JSON.stringify(inputRows)
    })
        .then(() => {
            this.showToast('Success', 'Cases created successfully!', 'success');
            this.isLoaded = false;
            this.handleBackClick();
            this.dispatchEvent(new CloseActionScreenEvent());
            this.handleCancel();
        })
        .catch(error => {
            this.showToast('Error', 'Error creating cases: ' + error.body.message, 'error');
            this.isLoaded = false;
        });
}



    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleDownloadIndexTemplate() {
        window.open(indexTemplateLink);
    }

    handleDownloadDroneTemplate() {
        window.open(droneTemplateLink);
    }

    handleDownloadNutriClinicTemplate() {
        window.open(nutriclinictemplateLink);
    }

    handleUploadData() {
        this.showUpload = true;
    }

    handleshowUpload(event) {
        this.showUpload = event.detail;
        console.log('this.showUpload parent', this.showUpload);
    }



}