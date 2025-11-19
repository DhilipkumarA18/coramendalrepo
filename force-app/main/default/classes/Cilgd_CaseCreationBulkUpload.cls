//***************************************************************************************************************//
//Name       :  Cilgd_CaseCreationBulkUpload
//Description:  Create the bulk case Creation lwc component based on the record types used in Case List view button 
//Created By :  DhilipKumar A
//Date       :  May 19 2025
//**************************************************************************************************************//
/*Developer             Date                JIRA                Description
*/

public class Cilgd_CaseCreationBulkUpload {
    @AuraEnabled
    public static List<Create_Case_Bulk_Upload__mdt> getCustomMetadataFields(String recordTypeId) {
        try {
            // Get developer name from RecordType Id
            RecordType recordType = [
                SELECT DeveloperName
                FROM RecordType
                WHERE Id = :recordTypeId
                LIMIT 1
            ];
            
            if (recordType == null) {
                throw new AuraHandledException('Record Type not found with ID: ' + recordTypeId);
            }
            
            String recordTypeDeveloperName = recordType.DeveloperName;
            System.debug('Record Type Developer Name: ' + recordTypeDeveloperName);
            
            // Fetch all metadata records
            List<Create_Case_Bulk_Upload__mdt> allRecords = [
                SELECT Id, Label, Field_Api_Name__c, Type__c,
                Object_API_Name__c, Column_Number__c,Help_Text__c,
                Case_Record_Type_Name__c, MasterLabel,Dependent_Field__c,Controlling_Field__c
                
                FROM Create_Case_Bulk_Upload__mdt
                ORDER BY Column_Number__c, Label
            ];
            
            System.debug('All metadata records: ' + JSON.serialize(allRecords));
            
            // Filter records
            List<Create_Case_Bulk_Upload__mdt> matchingRecords = new List<Create_Case_Bulk_Upload__mdt>();
            for (Create_Case_Bulk_Upload__mdt rec : allRecords) {
                if (String.isNotBlank(rec.Case_Record_Type_Name__c)) {
                    List<String> recordTypes = rec.Case_Record_Type_Name__c.split(',');
                    for (String rt : recordTypes) {
                        if (rt.trim() == recordTypeDeveloperName) {
                            // Log each matching field
                            System.debug('Matching field found: ' + 
                                         'Label: ' + rec.Label + 
                                         ', API Name: ' + rec.Field_Api_Name__c + 
                                         ', Type: ' + rec.Type__c);
                            matchingRecords.add(rec);
                            break;
                        }
                    }
                }
            }
            
            System.debug('Matching records count: ' + matchingRecords.size());
            return matchingRecords;
        } catch (Exception e) {
            System.debug('Error in getCustomMetadataFields: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Error retrieving custom metadata: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistValueWrapper> getPicklistValues(String objectApiName, String fieldApiName) {
        List<PicklistValueWrapper> options = new List<PicklistValueWrapper>();
        
        try {
            System.debug('Getting picklist values for ' + objectApiName + '.' + fieldApiName);
            
            // Get the object type
            Schema.SObjectType objType = Schema.getGlobalDescribe().get(objectApiName);
            if (objType == null) {
                System.debug('Error: Invalid object API name: ' + objectApiName);
                throw new AuraHandledException('Invalid object API name: ' + objectApiName);
            }
            
            // Get the field
            Map<String, Schema.SObjectField> fieldMap = objType.getDescribe().fields.getMap();
            System.debug('Available fields: ' + fieldMap.keySet());
            
            Schema.SObjectField field = fieldMap.get(fieldApiName);
            if (field == null) {
                System.debug('Error: Field not found: ' + fieldApiName);
                throw new AuraHandledException('Field not found: ' + fieldApiName);
            }
            
            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();
            Schema.DisplayType fieldType = fieldDescribe.getType();
            
            System.debug('Field type: ' + fieldType);
            
            // Verify it's a picklist field
            if (fieldType != Schema.DisplayType.PICKLIST && 
                fieldType != Schema.DisplayType.MULTIPICKLIST) {
                    System.debug('Error: Field is not a picklist: ' + fieldApiName + ' (Type: ' + fieldType + ')');
                    throw new AuraHandledException('Field is not a picklist: ' + fieldApiName);
                }
            
            // Get picklist values
            List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();
            System.debug('Found ' + picklistValues.size() + ' picklist values');
            
            for (Schema.PicklistEntry entry : picklistValues) {

                if (entry.isActive()) {
                    options.add(new PicklistValueWrapper(entry.getLabel(), entry.getValue()));
                    System.debug('Added picklist value: ' + entry.getLabel() + ' -> ' + entry.getValue());
                }
            }
            
            return options;
        } catch (Exception e) {
            System.debug('Error getting picklist values: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw new AuraHandledException('Error getting picklist values: ' + e.getMessage());
        }
    }
    
    // Case Creation 
  /*
        @AuraEnabled
	public static void createCases(String jsonInput) {
    try {
        List<Object> inputList = (List<Object>) JSON.deserializeUntyped(jsonInput);
        List<Case> casesToInsert = new List<Case>();
		system.debug(inputList);
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Case.fields.getMap();

        for (Object obj : inputList) {
            Map<String, Object> row = (Map<String, Object>) obj;
            Map<String, Object> data = (Map<String, Object>) row.get('data');

            Case c = new Case();

            for (String field : data.keySet()) {
                Object value = data.get(field);
                if (!fieldMap.containsKey(field) || value == null) continue;

                Schema.DisplayType fieldType = fieldMap.get(field).getDescribe().getType();

                switch on fieldType {
                    when DATE {
                        c.put(field, Date.valueOf(String.valueOf(value)));
                    }
                    when DATETIME {
                        c.put(field, Datetime.valueOf(String.valueOf(value)));
                    }
                    when DOUBLE {
                        c.put(field, Double.valueOf(String.valueOf(value)));
                    }
                    when INTEGER {
                        c.put(field, Integer.valueOf(String.valueOf(value)));
                    }
                   when CURRENCY {
                        c.put(field, Decimal.valueOf(String.valueOf(value)));
                    }
                    when STRING, ID, TEXTAREA, PICKLIST, PHONE, EMAIL, URL {
                        c.put(field, String.valueOf(value));
                    }
                    when BOOLEAN {
                        c.put(field, Boolean.valueOf(String.valueOf(value)));
                    }
                    when else {
                        c.put(field, String.valueOf(value));
                    }
                }
            }
            System.debug(c);
            casesToInsert.add(c);
        }

        if (!casesToInsert.isEmpty()) {
            insert casesToInsert;
        }
    } catch (Exception e) {
        throw new AuraHandledException('Error creating cases: ' + e.getMessage());
    }
}

*/
    
@AuraEnabled
public static void createCases(String jsonInput) {
    try {
        // jsonInput is expected to be like:
        // [{"rowId":1, "data":{"FieldName1":"Value1", "RecordTypeId":"012..."}}, {"rowId":2, "data":{...}}]
        List<Object> inputList = (List<Object>) JSON.deserializeUntyped(jsonInput);
        List<Case> casesToInsert = new List<Case>();
        System.debug('LWC JSON Input Deserialized: ' + inputList);

        Map<String, Schema.SObjectField> caseFieldMap = Schema.SObjectType.Case.fields.getMap();

        for (Object rowObject : inputList) {
            // Renamed 'obj' to 'rowObject' for clarity
            Map<String, Object> fullRowMap = (Map<String, Object>) rowObject;
            

            Map<String, Object> caseDataMap = (Map<String, Object>) fullRowMap.get('data');

            // Check if the 'data' map exists for this row
            if (caseDataMap == null) {
                System.debug('The "data" map is null for row: ' + JSON.serialize(fullRowMap) + '. Skipping this row.');
                continue; // Move to the next row object in inputList
            }
            
            System.debug('Processing Case Data Map (from "data" key): ' + caseDataMap);

            Case c = new Case(Origin = 'Bulk Case Upload',Case_Type__c ='Trade Order');
			
            for (String fieldApiName : caseDataMap.keySet()) {
                Object value = caseDataMap.get(fieldApiName);

                if (!caseFieldMap.containsKey(fieldApiName)) { // Field does not exist on Case object
                    System.debug('Skipping field: ' + fieldApiName + ' (Not a valid Case field)');
                    continue;
                }

                Schema.DisplayType fieldType = caseFieldMap.get(fieldApiName).getDescribe().getType();
                String stringValue = (value == null) ? null : String.valueOf(value); // Handle null before String.valueOf

                try {
                    // If stringValue is null or truly empty, and field is not a text type,
                    // it's often best to skip (or explicitly put null if appropriate)
                    // to avoid conversion errors on empty strings for dates/numbers etc.
                    if (String.isBlank(stringValue) && 
                        fieldType != Schema.DisplayType.STRING && 
                        fieldType != Schema.DisplayType.TEXTAREA &&
                        fieldType != Schema.DisplayType.PICKLIST && // Picklists can be set to empty string sometimes
                        fieldType != Schema.DisplayType.ID && // ID should not be empty string if set
                        fieldType != Schema.DisplayType.REFERENCE && // Same as ID
                        fieldType != Schema.DisplayType.BOOLEAN) { // Boolean from empty string is false
    
                    }


                    switch on fieldType {
                        when DATE {
                            if (String.isNotBlank(stringValue)) c.put(fieldApiName, Date.valueOf(stringValue));
                            else c.put(fieldApiName, null);
                        }
                        when DATETIME {
                            if (String.isNotBlank(stringValue)) c.put(fieldApiName, Datetime.valueOf(stringValue.replace(' ', 'T')));
                            else c.put(fieldApiName, null);
                        }
                        when DOUBLE {
                            if (String.isNotBlank(stringValue)) c.put(fieldApiName, Double.valueOf(stringValue));
                            else c.put(fieldApiName, null);
                        }
                        when INTEGER {
                            if (String.isNotBlank(stringValue)) c.put(fieldApiName, Integer.valueOf(stringValue));
                            else c.put(fieldApiName, null);
                        }
                       /* when CURRENCY {
                            if (String.isNotBlank(stringValue)) c.put(fieldApiName, Decimal.valueOf(stringValue));
                            else c.put(fieldApiName, null);
                        }*/
                       /* when BOOLEAN {
                             if (value instanceof Boolean) {
                                 c.put(fieldApiName, (Boolean)value);
                             } else if (String.isNotBlank(stringValue)) {
                                 if ('1'.equals(stringValue)) c.put(fieldApiName, true);
                                 else if ('0'.equals(stringValue)) c.put(fieldApiName, false);
                                 else c.put(fieldApiName, Boolean.valueOf(stringValue)); // handles 'true'/'false'
                             } else {
                                 c.put(fieldApiName, null); // Or false, depending on desired default for blank
                             }
                        }*/
                        // STRING, ID, TEXTAREA, PICKLIST, PHONE, EMAIL, URL, REFERENCE
                        when else { // Covers ID, REFERENCE, STRING, PICKLIST etc.
                            // For ID fields like RecordTypeId, stringValue must be a valid ID.
                            // An empty string '' would cause an error if put directly.
                            // If value was null, stringValue is null, and c.put(field, null) is fine.
                            // If value was '', stringValue is ''.
                            if (fieldType == Schema.DisplayType.ID || fieldType == Schema.DisplayType.REFERENCE) {
                                if (String.isNotBlank(stringValue)) { // Only put if it's a non-blank ID
                                    c.put(fieldApiName, stringValue);
                                } else {
                                    // Don't put empty string for ID/Reference fields, treat as null
                                    // (though for RecordTypeId, LWC should ensure it's a valid ID)
                                    System.debug('Attempting to set ID/Reference field ' + fieldApiName + ' with blank string. Setting to null instead or investigate source.');
                                    c.put(fieldApiName, null); 
                                }
                            } else {
                                c.put(fieldApiName, stringValue); // For String, Picklist, Textarea, etc. empty string is okay
                            }
                        }
                    }
                } catch (Exception fieldEx) {
                    System.debug('Error processing field: ' + fieldApiName + ' with value: "' + stringValue +
                                 '". Type: ' + fieldType + '. Error: ' + fieldEx.getMessage());
                }
            }
            System.debug('Case to insert (RecordTypeId: ' + c.get('RecordTypeId') + '): ' + c);
            casesToInsert.add(c);
        }

        if (!casesToInsert.isEmpty()) {
            List<Database.SaveResult> saveResults = Database.insert(casesToInsert, false);

            List<String> errorMessages = new List<String>();
            for (Integer i = 0; i < saveResults.size(); i++) {
                Database.SaveResult sr = saveResults.get(i);
                if (!sr.isSuccess()) {
                    String recordErrors = 'Failed to create case (Input row ' + (i + 1) + '): '; // Correlate with LWC row if possible
                    for (Database.Error err : sr.getErrors()) {
                        recordErrors += 'Field: ' + (err.getFields() != null ? String.join(err.getFields(), ',') : 'N/A') +
                                        ' - ' + err.getMessage() + '. ';
                    }
                    errorMessages.add(recordErrors);
                    System.debug(recordErrors);
                }
            }
            if(!errorMessages.isEmpty()){
                throw new AuraHandledException(String.join(errorMessages, '\n'));
            }
            System.debug(casesToInsert.size() + ' case(s) processed for DML. Success count depends on SaveResults.');

        } else {
            System.debug('No valid cases to insert after processing.');
        }
    } catch (Exception e) {
        System.debug('Exception caught in createCases: ' + e.getMessage() + ' at line ' + e.getLineNumber() +
                     '. StackTrace: ' + e.getStackTraceString());
        if (!(e instanceof AuraHandledException)) {
            throw new AuraHandledException('Error creating cases: ' + e.getMessage());
        } else {
            throw e;
        }
    }
}
    
    
    // NEW: Dependent Picklist Method
    @AuraEnabled(cacheable=true)
    public static List<String> getDependentPicklistValuesByRecordType(String recordTypeLabel, String selectedControllingValue) {
        List<String> dependentValues = new List<String>();
        System.debug('recordTypeLabel '+recordTypeLabel);
        System.debug('recordTypeLabel '+selectedControllingValue);
        for (Picklist_Mapping__mdt mapping : [SELECT Dependent_Picklist_Values__c
                                              FROM Picklist_Mapping__mdt
                                              WHERE Label = :recordTypeLabel 
                                              AND Controlling_Picklist_Values__c = :selectedControllingValue]) {
                                                  if (mapping.Dependent_Picklist_Values__c != null) {
                                                      dependentValues.addAll(mapping.Dependent_Picklist_Values__c.split(','));
                                                     system.debug(mapping.Dependent_Picklist_Values__c.split(',')); 
                                                  }
                                              }
        system.debug(dependentValues);
        return dependentValues;
        
    }
    
    //////////
    
@AuraEnabled
public static List<Map<String, Object>> csvFiledata(Id contentDocumentId) {
    try {
        System.debug('Starting CSV file processing...');

        // Get RecordType mappings
        Map<String, Id> recordTypeMap = new Map<String, Id>();
        for (RecordType rt : [SELECT Id, DeveloperName, Name FROM RecordType WHERE SObjectType = 'Case']) {
            recordTypeMap.put(rt.DeveloperName.toLowerCase(), rt.Id);
            recordTypeMap.put(rt.Name.toLowerCase(), rt.Id); // Also map by Name for flexibility
        }
        System.debug('Loaded recordTypeMap with '+recordTypeMap.size()+' entries');

        // Load metadata mappings from Custom Metadata Type
        Map<String, Create_Case_Bulk_Upload__mdt> headerToFieldMapping = new Map<String, Create_Case_Bulk_Upload__mdt>();
        Map<Integer, Create_Case_Bulk_Upload__mdt> columnIndexToFieldMapping = new Map<Integer, Create_Case_Bulk_Upload__mdt>();
        Map<String, Schema.SObjectField> caseFieldMap = Schema.SObjectType.Case.fields.getMap();

        for (Create_Case_Bulk_Upload__mdt mdt : [SELECT Label, Field_Api_Name__c, Column_Number__c, IsRequired__c
                                                  FROM Create_Case_Bulk_Upload__mdt
                                                  ORDER BY Column_Number__c]) {
            if (String.isNotBlank(mdt.Label)) {
                headerToFieldMapping.put(mdt.Label.trim(), mdt);
            }
        }
        System.debug('Loaded headerToFieldMapping with '+headerToFieldMapping.size()+' entries from Custom Metadata');

        // Get CSV content
        ContentVersion contentVersion = [SELECT VersionData
                                         FROM ContentVersion
                                         WHERE ContentDocumentId = :contentDocumentId AND IsLatest = TRUE
                                         LIMIT 1];
        if (contentVersion == null || contentVersion.VersionData == null) {
            throw new AuraHandledException('Could not find CSV file data for the provided ID.');
        }
        List<String> csvLines = contentVersion.VersionData.toString().split('\n');

        if (csvLines.isEmpty()) {
            throw new AuraHandledException('CSV file is empty.');
        }

        String[] headers = csvLines[0].trim().split(','); // Trim header line before splitting
        System.debug('Processing CSV with '+csvLines.size()+' lines (including header). Headers: '+String.join(headers, ', '));

        // Map column indexes to field metadata based on actual CSV headers
        for (Integer j = 0; j < headers.size(); j++) {
            String header = headers[j].trim();
            if (headerToFieldMapping.containsKey(header)) {
                columnIndexToFieldMapping.put(j, headerToFieldMapping.get(header));
                System.debug('Mapped CSV column '+j+' (Header: "'+header+'") to Case field: '+headerToFieldMapping.get(header).Field_Api_Name__c);
            } else {
                System.debug('CSV column '+j+' (Header: "'+header+'") not found in Custom Metadata mapping. It will be handled specifically or ignored.');
            }
        }

        // Pre-process to collect lookup values
        Set<String> allPhones = new Set<String>();
        Set<String> institutionalCaseAccountCodes = new Set<String>();
        Map<Integer, String> rowCaseTypes = new Map<Integer, String>();
        Map<Integer, String> rowAccountCodes = new Map<Integer, String>();
        System.debug('Starting pre-processing of CSV data (lines ' + (csvLines.size() -1) + ')...');

        for (Integer i = 1; i < csvLines.size(); i++) {
            String line = csvLines[i];
            if (String.isBlank(line)) continue;
            String[] columns = line.split(',');
            String caseTypeValue = '';
            String accountCodeValue = '';

            for (Integer j = 0; j < headers.size(); j++) {
                if (j < columns.size()) {
                    String header = headers[j].trim();
                    String rawValue = columns[j].trim();

                    if (header.equalsIgnoreCase('Case Type')) {
                        caseTypeValue = rawValue;
                    }
                    if (header.equalsIgnoreCase('Account Code')) {
                        accountCodeValue = rawValue;
                    }
                 /*   if (header.equalsIgnoreCase('Phone') && String.isNotBlank(rawValue)) {
                       
                        if (String.isBlank(rawValue)){
                            String digitsOnly = rawValue.replaceAll('\\D+', '');
                            if (digitsOnly.length() >= 10) {
                               allPhones.add(rawValue=digitsOnly.substring(digitsOnly.length() - 10));
                            }else{
                                allPhones.add(rawValue=digitsOnly);
                            }
                        }else{
                             allPhones.add(rawValue);
                        }
                    }*/
                    if (header.equalsIgnoreCase('Phone') && String.isNotBlank(rawValue)) {
                            // Remove all non-digit characters
                            String digitsOnly = rawValue.replaceAll('\\D+', '');
                            String correctPhone='';
                            // Extract last 10 digits if possible
                            if (digitsOnly.length() >= 10) {
                                correctPhone = digitsOnly.substring(digitsOnly.length() - 10);
                            } else {
                                correctPhone = digitsOnly;
                            }
                            // Add cleaned number
                            allPhones.add(correctPhone);
                        system.debug('correctPhone'+correctPhone);
                        }
                }
            }
            rowCaseTypes.put(i, caseTypeValue);
            rowAccountCodes.put(i, accountCodeValue);
            if ('Institutional Order'.equalsIgnoreCase(caseTypeValue) && String.isNotBlank(accountCodeValue)) {
                institutionalCaseAccountCodes.add(accountCodeValue);
            }
        }
        System.debug('Pre-processing found '+allPhones.size()+' unique phone numbers.');
        System.debug('Pre-processing found '+institutionalCaseAccountCodes.size()+' unique account codes.');

        // Query lookup data
        // ////
       Map<String, Id> phoneToAccountId = new Map<String, Id>();

if (!allPhones.isEmpty()) {
    // This set will include the base 10-digit numbers and their common prefixed variations.
    Set<String> phoneFormatsForQuery = new Set<String>();
    for (String normalizedInputPhone : allPhones) {
        if (String.isNotBlank(normalizedInputPhone)) {
            phoneFormatsForQuery.add(normalizedInputPhone); 
            
            if (normalizedInputPhone.length() == 10) {
                phoneFormatsForQuery.add('91' + normalizedInputPhone);      
                phoneFormatsForQuery.add('+91' + normalizedInputPhone);    
                // Add other common country codes or formats if necessary
            }
        }
    }

    if (!phoneFormatsForQuery.isEmpty()) {
        // Query for accounts whose Phone field matches any of the generated formats.
        List<Account> potentialAccounts = [
            SELECT Id, Phone 
            FROM Account 
            WHERE Phone IN :phoneFormatsForQuery AND Phone != null
        ];

        System.debug('Queried ' + potentialAccounts.size() + ' potential accounts based on formats: ' + phoneFormatsForQuery);

        for (Account acc : potentialAccounts) {
            // Normalize the phone number from the Account record
            // using the SAME logic as the input rawValue.
            String accDigitsOnly = acc.Phone.replaceAll('\\D+', '');
            String normalizedAccPhone = accDigitsOnly; // Default to all digits if less than 10

            if (accDigitsOnly.length() >= 10) {
                normalizedAccPhone = accDigitsOnly.substring(accDigitsOnly.length() - 10);
            }

            // Check if this normalized account phone number is one of the target phone numbers
            // (i.e., it's in the original 'allPhones' set which contains normalized input phones).
            if (String.isNotBlank(normalizedAccPhone) && allPhones.contains(normalizedAccPhone)) {
                // Use the clean, normalized 10-digit (or shorter) phone as the key in the map.
                // This ensures consistency for lookups.
                // If multiple accounts normalize to the same phone (e.g., one stored as '1234567890'
                // and another as '911234567890'), this will map one of them.
                // If you need to handle multiple accounts for one normalized phone, consider Map<String, List<Id>>.
                phoneToAccountId.put(normalizedAccPhone, acc.Id);
            }
        }
    }
    System.debug('Found ' + phoneToAccountId.size() + ' matching accounts with normalized phone numbers mapped.');
} else {
    System.debug('No phone numbers to process from input.');
}
        ////////////
       
        Map<String, Id> accountCodeToContractId = new Map<String, Id>();
        if (!institutionalCaseAccountCodes.isEmpty()) {
            for (Institutional_Contract__c contract : [SELECT Id, Account_Code__c
                                                      FROM Institutional_Contract__c
                                                      WHERE Account_Code__c IN :institutionalCaseAccountCodes]) {
                if(contract.Account_Code__c != null) accountCodeToContractId.put(contract.Account_Code__c, contract.Id);
            }
            System.debug('Found '+accountCodeToContractId.size()+' matching institutional contracts.');
        }

        // Process each row to create Cases, including Validation
        List<Case> casesToCreate = new List<Case>();
        List<Map<String, Object>> parsedCsvData = new List<Map<String, Object>>();
        List<String> allRowErrors = new List<String>(); // Use this to collect ALL row errors
        System.debug('Starting main row processing and validation...');

        for (Integer i = 1; i < csvLines.size(); i++) {
            String line = csvLines[i];
            if (String.isBlank(line.trim())) continue; // Skip truly blank lines
            
            // Trim trailing commas which can result in empty strings
            while (line.endsWith(',')) {
               line = line.substring(0, line.length() - 1);
            }
            String[] columns = line.split(',');
            List<String> currentRowErrors = new List<String>();
            Map<String, String> currentRowData = new Map<String, String>();

            for (Integer j = 0; j < headers.size(); j++) {
                String header = headers[j].trim();
                String value = (j < columns.size()) ? columns[j].trim() : '';
                currentRowData.put(header.toLowerCase(), value);
                currentRowData.put(header, value); // Keep original case too
            }

            // --- Start Validation ---
           // validateRow(currentRowData, headers, accountCodeToContractId, currentRowErrors);
            validateRow(currentRowData, headers, accountCodeToContractId, phoneToAccountId, currentRowErrors);
            // --- End Validation ---

            if (!currentRowErrors.isEmpty()) {
                String errorMessage = 'Row ' + String.valueOf(i + 1) + ': ' + String.join(currentRowErrors, '; ');
                allRowErrors.add(errorMessage);
                System.debug('Validation Error: ' + errorMessage);
                continue; // Skip this row, move to the next
            }

            // --- If Validation Passes, Create Case ---
            try {
                Case newCase = new Case(Origin = 'Bulk Case Upload', Case_Type__c='Trade Order');
                Map<String, Object> rowMap = new Map<String, Object>();
                String caseTypeValue = currentRowData.get('case type'); // Use lowercase key
                String accountCodeForCurrentRow = currentRowData.get('account code');
                Boolean isInstitutionalOrder = 'Institutional Order'.equalsIgnoreCase(caseTypeValue);

                for (Integer j = 0; j < headers.size(); j++) {
                    String header = headers[j].trim();
                    String rawValue = (j < columns.size()) ? columns[j].trim() : '';
                    
                    if (String.isBlank(rawValue)) continue; // Skip blank values during mapping

                    // Special handling
                    if (header.equalsIgnoreCase('RecordType')) {
                        if (recordTypeMap.containsKey(rawValue.toLowerCase())) {
                            Id rtId = recordTypeMap.get(rawValue.toLowerCase());
                            newCase.RecordTypeId = rtId;
                            rowMap.put('RecordTypeId', rtId);
                        }
                    } else if (header.equalsIgnoreCase('Phone')) {
                        if (phoneToAccountId.containsKey(rawValue)) {
                            Id accId = phoneToAccountId.get(rawValue);
                            newCase.AccountId = accId;
                            rowMap.put('AccountId', accId);
                        }
                    } else if (header.equalsIgnoreCase('Account Code')) {
                        if (isInstitutionalOrder && accountCodeToContractId.containsKey(rawValue)) {
                            Id contractId = accountCodeToContractId.get(rawValue);
                            if(caseFieldMap.containsKey('Institutional_Contract__c')){
                                newCase.put('Institutional_Contract__c', contractId);
                                rowMap.put('Institutional_Contract__c', contractId);
                            }
                        }
                    }
                    // Generic mapping using Custom Metadata
                    else if (columnIndexToFieldMapping.containsKey(j)) {
                        Create_Case_Bulk_Upload__mdt mdt = columnIndexToFieldMapping.get(j);
                        String fieldAPIName = mdt.Field_Api_Name__c;
                        if (caseFieldMap.containsKey(fieldAPIName)) {
                            Schema.SObjectField fieldSchema = caseFieldMap.get(fieldAPIName);
                            Object parsedValue = parseFieldValue(fieldSchema, rawValue);
                            newCase.put(fieldAPIName, parsedValue);
                            rowMap.put(fieldAPIName, parsedValue);
                            System.debug('Row ' + (i+1) + ': Mapped "'+header+'" to "'+fieldAPIName+'" with value: ' + parsedValue);
                        } else {
                            System.debug('Row ' + (i+1) + ': Field API Name "'+fieldAPIName+'" not found on Case.');
                        }
                    }
                     // Handle Case Type if not in MDT
                    else if (header.equalsIgnoreCase('Case Type')) {
                         if(caseFieldMap.containsKey('Case_Type__c') && newCase.get('Case_Type__c') == null){
                             newCase.put('Case_Type__c', rawValue);
                             rowMap.put('Case_Type__c', rawValue);
                         }
                    }
                }
                casesToCreate.add(newCase);
                parsedCsvData.add(rowMap);
            } catch (Exception ex) {
                String errorMessage = 'Row ' + String.valueOf(i + 1) + ': Error during Case creation - ' + ex.getMessage();
                System.debug(errorMessage + ' Stacktrace: ' + ex.getStackTraceString());
                allRowErrors.add(errorMessage);
            }
        }

        // If ANY errors were found during validation or creation, throw them.
        if (!allRowErrors.isEmpty()) {
            System.debug('Found ' + allRowErrors.size() + ' errors. Aborting insert. Errors: \n' + String.join(allRowErrors, '\n'));
            throw new AuraHandledException('Errors found during CSV processing:\n' + String.join(allRowErrors, '\n'));
        }

        // Insert cases if no errors occurred
        if (!casesToCreate.isEmpty()) {
            System.debug('Attempting to insert '+casesToCreate.size()+' processed cases...');
            Database.SaveResult[] srList = Database.insert(casesToCreate, false);

            Boolean allSuccess = true;
            List<String> dmlErrorMessages = new List<String>();
            for (Integer k = 0; k < srList.size(); k++) {
                if (!srList[k].isSuccess()) {
                    allSuccess = false;
                    String caseIdentifier = 'Record (approx. position ' + (k + 1) + ' in batch)';
                    for (Database.Error err : srList[k].getErrors()) {
                        String errorMessage = 'DML Error for ' + caseIdentifier + ': '+err.getStatusCode() + ': ' + err.getMessage() + '. Fields: ' + String.join(err.getFields(),', ');
                        System.debug(errorMessage);
                        dmlErrorMessages.add(errorMessage);
                    }
                } else {
                    System.debug('Successfully inserted Case with Id: ' + srList[k].getId());
                }
            }

            if (!allSuccess) {
                System.debug('Some records failed to insert. Total DML errors: ' + dmlErrorMessages.size());
                throw new AuraHandledException('DML Errors occurred during Case insertion:\n' + String.join(dmlErrorMessages, '\n'));
            }
            System.debug('Successfully inserted '+casesToCreate.size()+' cases.');
        } else {
            System.debug('No cases were prepared for insertion (or all had validation errors).');
             if (csvLines.size() <=1) {
                 throw new AuraHandledException('CSV file contains no data rows to process.');
             }
        }

        return parsedCsvData;
    } catch (Exception e) {
        System.debug('Critical Error in csvFiledata: '+e.getMessage()+'\n'+e.getStackTraceString());
        if (e instanceof AuraHandledException) {
            throw e;
        }
        throw new AuraHandledException('Error processing CSV: '+e.getMessage());
    }

}
/**
 * Validates a single row of CSV data based on service type and other rules.
 * @param rowData - Map of lowercase header to value for the current row.
 * @param headers - Original headers array (for nicer error messages).
 * @param contractMap - Map of Account Codes to Institutional Contract IDs.
 * @param errors - List to add error messages to for the current row.
 */
// Step 1: Update the method signature to include Map<String, Id> phoneToAccountId
private static void validateRow(Map<String, String> rowData, String[] headers, Map<String, Id> contractMap, Map<String, Id> phoneToAccountId, List<String> errors) {
    String serviceRequestType = rowData.get('service request type');
    String caseType = rowData.get('case type');
    String accountCode = rowData.get('account code');
    String recordTypeName = rowData.get('recordtype');
    String phone = rowData.get('phone');
    String serviceType = rowData.get('service type'); // Added for check
    String numberofacres = rowData.get('number of acres');
    String district = rowData.get('district');
    String crop = rowData.get('crop');
    String dateOfSpray = rowData.get('date of spray');
    String state = rowData.get('state');
    String city = rowData.get('city');
    String dateOfSowing = rowData.get('date of sowing');
    String selectstate = rowData.get('select state');
    String selectdistrict = rowData.get('select district');
    String irrigationFacility = rowData.get('irrigation facility');
    String irrigationMethod = rowData.get('irrigation method');
    String kSource = rowData.get('k source');
    String concern = rowData.get('Concern');

    System.debug(rowData.get('service request type'));
    // System.debug(Date.Today()>Date.valueOf(dateOfSpray));
    Boolean isInstitutionalOrder = 'Institutional Order'.equalsIgnoreCase(caseType);
    Boolean isDroneService = 'Drone Services'==rowData.get('service request type'); 
    Boolean isNutriclinicService = 'NutriClinic Services'==rowData.get('service request type'); 

    Set<String> requiredFields = new Set<String>();

    // Basic checks first
    if (String.isBlank(recordTypeName)) errors.add(getHeaderName('RecordType', headers) + ' is required.');

    
    if (String.isBlank(phone)) {
        errors.add(getHeaderName('Phone', headers) + ' is required.');
    } else {
        // ---- START: ADDED Phone to AccountId Validation ----
        // This new block executes only if a phone number is provided in the CSV.
        // It uses the 'phoneToAccountId' map passed into this method.

        // Normalize the phone number from the CSV row in the SAME WAY
        // it was normalized when populating the 'phoneToAccountId' map.
        String digitsOnly = phone.replaceAll('\\D+', '');
        String normalizedCsvPhoneToLookup = digitsOnly;
        if (digitsOnly.length() >= 10) {
            normalizedCsvPhoneToLookup = digitsOnly.substring(digitsOnly.length() - 10);
        }

        // Check if the normalized phone exists as a key in the 'phoneToAccountId' map.
        if (!phoneToAccountId.containsKey(normalizedCsvPhoneToLookup)) {
            errors.add(getHeaderName('Phone', headers) + ': No Account found for the provided phone number (' + phone + '). Please ensure the phone number is correct and associated with an existing Account.');
        }
        // ---- END: ADDED Phone to AccountId Validation ----
    }

    if (String.isBlank(serviceRequestType)) errors.add(getHeaderName('Service Request Type', headers) + ' is required.');
    if (String.isBlank(serviceType)) errors.add(getHeaderName('Service Type', headers) + ' is required.');


    //Nutriclinic pending

    // If Service Request Type is missing, we can't do specific checks.
    if (String.isBlank(serviceRequestType)) return; 

    // Add specific fields
    if (isDroneService) { 
        system.debug('Drone Services');
        if (String.isBlank(numberofacres)) errors.add(getHeaderName('Number Of Acres', headers) + ' is required.');
        if (String.isBlank(dateOfSpray)) errors.add(getHeaderName('Date Of Spray', headers) + ' is required.');
        if (!String.isBlank(dateOfSpray)){
            if(Date.Today()>Date.valueOf(dateOfSpray))errors.add(getHeaderName('Date Of Spray', headers) + ' cannot be in the past.'); 
        }
        if (String.isBlank(state)) errors.add(getHeaderName('State', headers) + ' is required.');
        if (String.isBlank(city)) errors.add(getHeaderName('City', headers) + ' is required.');
        if (String.isBlank(district)) errors.add(getHeaderName('District', headers) + ' is required.');
        if (String.isBlank(crop)) errors.add(getHeaderName('Crop', headers) + ' is required.');
        //requiredFields.addAll(new List<String>{'number of acres', 'crop', 'date of spray', 'postal code', 'district', 'state', 'city','case type'});
    } else if (isNutriclinicService) { 

        if(!String.isBlank(dateOfSowing)){
        if (Date.Today()>Date.valueOf(dateOfSowing)) errors.add(getHeaderName('Date Of Sowing', headers) + ' cannot be in the past.'); 
        }
        if(serviceType=='Soil Test') 
        {
            if(String.isBlank(irrigationFacility)) errors.add(getHeaderName('Select Irrigation Facility', headers) + ' is required when Service Type is "Soil Test".');
            if(String.isBlank(irrigationMethod)) errors.add(getHeaderName('Select Irrigation Method', headers) + ' is required when Service Type is "Soil Test".');
            if(String.isBlank(dateOfSowing)) errors.add(getHeaderName('Select Date Of Sowing', headers) + ' is required when Service Type is "Soil Test".');
            if(String.isBlank(kSource)) errors.add(getHeaderName('Select K Source', headers) + ' is required when Service Type is "Soil Test".');
            if(String.isBlank(numberofacres)) errors.add(getHeaderName('Select Number Of Acres', headers) + ' is required when Service Type is "Soil Test".');
            if(String.isBlank(crop)) errors.add(getHeaderName('Select Crop', headers) + ' is required when Service Type is "Soil Test".');
        }
        if(serviceType=='Request Field Visit') 
        {
            if (String.isBlank(concern)) errors.add(getHeaderName('Concern', headers) + ' is required when Service Type is "Request Field Visit".');
        } 
        else{
                if (!String.isBlank(concern))errors.add(getHeaderName('Concern', headers) + ' is required when Service Type is "Request Field Visit" otherwise, it should be left empty..');
            }
        if (String.isBlank(selectstate)) errors.add(getHeaderName('Select State', headers) + ' is required.');
        if (String.isBlank(selectdistrict)) errors.add(getHeaderName('Select District', headers) + ' is required.');
        // requiredFields.addAll(new List<String>{'number of acres', 'select state', 'select district', 'date of sowing'});
    }

    if (isInstitutionalOrder) { 
        requiredFields.add('account code');
    }

    // Check all required fields for presence
    for (String field : requiredFields) { 
        if (String.isBlank(rowData.get(field))) {
            errors.add(getHeaderName(field, headers) + ' is required.');
        }
    }

    // Date Validations (only if present and no 'required' error)
    if (isDroneService && String.isNotBlank(rowData.get('date of spray'))) { 
        validateDate(rowData.get('date of spray'), getHeaderName('Date of Spray', headers), errors);
    }
    // Check if 'Date of Sowing' header exists and is not blank for Nutriclinic
    if (isNutriclinicService && rowData.containsKey('date of sowing') && String.isNotBlank(rowData.get('date of sowing'))) { 
        validateDate(rowData.get('date of sowing'), getHeaderName('Date of Sowing', headers), errors);
    } else if (isNutriclinicService && !rowData.containsKey('date of sowing')) { 
      
    }


    // Institutional Contract Validation (only if Account Code is present)
    if (isInstitutionalOrder && String.isNotBlank(accountCode)) { 
        if (!contractMap.containsKey(accountCode)) {
            errors.add('No valid Institutional Contract found for Account Code: ' + accountCode + '. Ensure the Account Code exists on an Institutional Contract.');
        }
    }
}

/**
 * Validates a date string, ensuring it's a valid date and not in the past.
 * @param dateStr - The date string to validate.
 * @param fieldLabel - The label of the field for error messages.
 * @param errors - List to add error messages to.
 */
private static void validateDate(String dateStr, String fieldLabel, List<String> errors) {
    try {
        Date dt = Date.valueOf(dateStr);
        if (dt < Date.today()) {
            errors.add(fieldLabel + ' (' + dateStr + ') cannot be in the past.');
        }
    } catch (Exception e) {
        errors.add('Invalid ' + fieldLabel + ' format: "' + dateStr + '". Please use YYYY-MM-DD or a locale-recognized format.');
    }
}

/**
 * Helper to get the original header name (case-preserved) for error messages.
 * @param lowerCaseHeader - The lowercase version of the header to find.
 * @param headers - The original array of headers.
 * @return String - The original header or a capitalized fallback.
 */
private static String getHeaderName(String lowerCaseHeader, String[] headers) {
    for(String h : headers) {
        if(h.trim().equalsIgnoreCase(lowerCaseHeader)) {
            return h.trim();
        }
    }
    // Capitalize for better fallback display
    return lowerCaseHeader.substring(0, 1).toUpperCase() + lowerCaseHeader.substring(1).replace('_', ' ');
}


/**
 * Parses a raw string value from the CSV into an appropriate Salesforce field type.
 * @param field - The Schema.SObjectField describe result for the target Case field.
 * @param rawValue - The string value from the CSV cell.
 * @return Object - The parsed value, or null if the rawValue is blank.
 * @throws AuraHandledException if the value cannot be parsed into the expected type.
 */
private static Object parseFieldValue(Schema.SObjectField field, String rawValue) {
    if (String.isBlank(rawValue)) {
        return null;
    }

    Schema.DisplayType dataType = field.getDescribe().getType();
    String fieldLabel = field.getDescribe().getLabel(); // For error messages
    try {
        switch on dataType {
            when DATE {
                return Date.valueOf(rawValue);
            }
            when DATETIME {
                // Try valueOf first, it's quite flexible. Add specific parsing if needed.
                return Datetime.valueOf(rawValue.replace('/', '-'));
            }
            when DOUBLE, INTEGER, LONG, CURRENCY, PERCENT {
                return Decimal.valueOf(rawValue);
            }
         /*   when BOOLEAN {
                String lowerRawValue = rawValue.toLowerCase();
                if (lowerRawValue == 'true' || lowerRawValue == 'yes' || lowerRawValue == '1') {
                    return true;
                } else if (lowerRawValue == 'false' || lowerRawValue == 'no' || lowerRawValue == '0') {
                    return false;
                }
                throw new AuraHandledException('Invalid boolean value "'+rawValue+'" for '+fieldLabel+'.');
            }*/
            when ID, REFERENCE {
                if ((rawValue.length() == 15 || rawValue.length() == 18) && Pattern.matches('^[a-zA-Z0-9]+$', rawValue)) {
                    return (Id)rawValue;
                } else {
                    throw new AuraHandledException('Invalid ID value "'+rawValue+'" for '+fieldLabel+'.');
                }
            }
            when STRING, PICKLIST, MULTIPICKLIST, TEXTAREA, PHONE, URL, EMAIL {
                return rawValue;
            }
            when else {
                System.debug('parseFieldValue: Unhandled DisplayType ' + dataType + '. Returning raw string.');
                return rawValue;
            }
        }
    } catch (Exception e) {
        System.debug('Error parsing value: "' + rawValue + '" for field: ' + field.getDescribe().getName() + ' ('+fieldLabel+') type: ' + dataType + '. Error: ' + e.getMessage());
        throw new AuraHandledException('Invalid value "'+rawValue+'" for field "'+fieldLabel+'". Expected type: '+dataType+'.');
    }
}
}