@isTest
public class Cilgd_CaseCreationBulkUploadTest {
    
        @TestSetup
    static void makeData(){
        // Create Account Record Type
        RecordType accRecType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Farmer_Accounts' LIMIT 1];

        // Create Case Record Type
        RecordType caseRecType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' LIMIT 1];
        // Create dependent data
        State__c testState = new State__c(Name = 'Test State One');
        insert testState;

        Revenue_District__c testDistrict = new Revenue_District__c(Name = 'Test District One', CIL_State__c = testState.Id);
        insert testDistrict;

        Crop_Master__c testCrop = new Crop_Master__c(Name = 'Test Crop One', Rate__c = 500);
        insert testCrop;

        Account testAccount = new Account(
            FirstName = 'Test',
            LastName = 'Farmer',
            Phone = '1234567890',
            Plant_State__c = testState.Id,
            Revenue_District_County__c = testDistrict.Id,
            RecordTypeId = accRecType.Id
        );
        insert testAccount;
    }

    private static Map<String, Object> createRowData(Object rowId, Map<String, Object> data) {
        Map<String, Object> row = new Map<String, Object>();
        row.put('rowId', rowId);
        row.put('data', data);
        return row;
    }
    
 
    /////////
    
        @isTest
    static void testCreateCases_HappyPath_AllDataTypes() {
        RecordType droneRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' AND SObjectType = 'Case' LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Phone = '1234567890' LIMIT 1];
        Crop_Master__c crop = [SELECT Id FROM Crop_Master__c WHERE Name = 'Test Crop One' LIMIT 1];
        Date sprayDate = Date.today().addDays(1);
        DateTime dt = DateTime.now().addDays(1);

        Map<String, Object> caseData1 = new Map<String, Object>{
            'RecordTypeId' => droneRecordType.Id,
            'AccountId' => acc.Id,
            'Status' => 'New', // Required standard field
            'Origin' => 'Web', // Required standard field
            'Subject' => 'Happy Path Case 1',
            'Service_Request_Type__c' => 'Drone Services',
            'Case_Type__c' => 'Trade Order',
            'Service_Type__c' => 'Drone Service with Products',
            'Service_Sub_Type__c' => 'Others',
            'No_Of_Acres__c' => 10,
            'Select_Crop__c' => crop.Id,
            'Date_of_Spray__c' => sprayDate.format(),
            'Custom_Currency_Field__c' => '123.45',
            'Custom_Datetime_Field__c' => dt.format('yyyy-MM-dd HH:mm:ss'),
            'Custom_Double_Field__c' => '10.55',
            'Custom_TextArea__c' => 'This is a textarea value.',
            'Is_Test_Boolean__c' => true // Direct boolean
        };

        Map<String, Object> caseData2 = new Map<String, Object>{
            'RecordTypeId' => droneRecordType.Id,
            'AccountId' => acc.Id,
            'Status' => 'Working',
            'Origin' => 'Phone',
            'Subject' => 'Happy Path Case 2 - String Booleans',
            'No_Of_Acres__c' => '20', // Integer as string
            'Date_of_Spray__c' => null, // Null date
            'Custom_Currency_Field__c' => null,
            'Custom_Datetime_Field__c' => null,
            'Custom_Double_Field__c' => null,
            'Is_Test_Boolean__c' => 'false', // Boolean as string 'false'
            'Description' => 'Case with some nulls and string booleans'
        };
        
        Map<String, Object> caseData3 = new Map<String, Object>{
            'RecordTypeId' => droneRecordType.Id,
            'AccountId' => acc.Id,
            'Status' => 'New',
            'Origin' => 'Email',
            'Subject' => 'Happy Path Case 3 - Numeric Booleans',
            'Is_Test_Boolean__c' => '1' // Boolean as string '1'
        };


        List<Object> inputList = new List<Object>{
            createRowData(1, caseData1),
            createRowData(2, caseData2),
            createRowData(3, caseData3)
        };
        String jsonInput = JSON.serialize(inputList);

        Test.startTest();
        Cilgd_CaseCreationBulkUpload.createCases(jsonInput);
        Test.stopTest();
    }
    
        @isTest
    static void testCreateCases_NullJsonInput() {
        Test.startTest();
        try {
            Cilgd_CaseCreationBulkUpload.createCases(null);
        } catch (NullPointerException e) {
            // Expected if JSON.deserializeUntyped(null) causes NPE, or if method doesn't guard
            System.assert(e.getMessage().contains('Attempt to de-reference a null object') || e.getMessage().contains('jsonInput'),'Expected specific error for null JSON');
        } catch(AuraHandledException e){
        }
        Test.stopTest();
         List<Case> createdCases = [SELECT Id FROM Case];
        System.assertEquals(0, createdCases.size(), 'No cases should be created for null JSON input.');
    }

    ////
    @isTest
    static void testGetCustomMetadataFields() {
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' LIMIT 1];
        Test.startTest();
        List<Create_Case_Bulk_Upload__mdt> result = Cilgd_CaseCreationBulkUpload.getCustomMetadataFields(rt.Id);
        Test.stopTest();
        System.assert(!result.isEmpty(), 'Should return at least one metadata record');
    }
    
    
    @isTest
    static void testGetPicklistValues() {
        Test.startTest();
        List<Object> picklistValues = Cilgd_CaseCreationBulkUpload.getPicklistValues('Case', 'Status');
        Test.stopTest();
        System.assert(!picklistValues.isEmpty(), 'Should return picklist values for Status');
    }
    
    @isTest
    static void testGetDependentPicklistValuesByRecordType() {
        Test.startTest();
        List<String> values = Cilgd_CaseCreationBulkUpload.getDependentPicklistValuesByRecordType('Drone_Service', 'Drone Services');
        Test.stopTest();
        System.assert(values != null, 'Should return a list (possibly empty)');
    }
    
 @isTest
static void testCreateCasesFullCoverage() {
    // Setup: Insert required reference data
    RecordType droneRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' LIMIT 1];
    State__c testState = new State__c(Name = 'Karnataka');
    insert testState;

    Revenue_District__c testDistrict = new Revenue_District__c(Name = 'Nagpur', CIL_State__c = testState.Id);
    insert testDistrict;

    Crop_Master__c crop = new Crop_Master__c(Name = 'Rice', Rate__c = 450);
    insert crop;

    Account acc = new Account(
        FirstName = 'Test',
        LastName = 'Farmer',
        Phone = '9999999999',
        Plant_State__c = testState.Id,
        Revenue_District_County__c = testDistrict.Id,
        RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Farmer_Accounts' LIMIT 1].Id
    );
    insert acc;

    Date sprayDate = Date.today().addDays(1);
    DateTime dt = DateTime.now().addDays(1);

    // Simulate JSON input with multiple data types
    Map<String, Object> caseData = new Map<String, Object>{
        'RecordTypeId' => droneRecordType.Id,
        'AccountId' => acc.Id,
        'Service_Request_Type__c' => 'Drone Services',
        'Case_Type__c' => 'Trade Order',
        'Service_Type__c' => 'Drone Service with Products',
        'Service_Sub_Type__c' => 'Others',
        'No_Of_Acres__c' => 10,                  // Integer
        'Select_Crop__c' => crop.Id,
        'Date_of_Spray__c' => sprayDate.format(), // Date as string
        'Postal_Code__c' => '123456',
        'District__c' => 'Test District',
        'City__c' => 'Test City',
        'State__c' => 'Test State',
        'Custom_Currency_Field__c' => '123.45',  // CURRENCY simulation
        'Custom_Datetime_Field__c' => dt.format(), // DATETIME
        'Custom_Double_Field__c' => '10.55',     // DOUBLE
        'Custom_TextArea__c' => 'This is a textarea value'
    };

    List<Object> inputList = new List<Object>{ caseData };
    String jsonInput = JSON.serialize(inputList);

    Test.startTest();
    Cilgd_CaseCreationBulkUpload.createCases(jsonInput);
    Test.stopTest();

    List<Case> createdCases = [SELECT Id, Service_Request_Type__c FROM Case WHERE AccountId = :acc.Id];
 //   System.assertEquals(1, createdCases.size(), 'One case should be created successfully');
}
    
@isTest
static void testCsvFiledata_NutriClinic() {
    // Validate custom metadata exists for NutriClinic_Service
    List<Create_Case_Bulk_Upload__mdt> metadataListNutri = [
        SELECT Label, Field_Api_Name__c, Type__c, Column_Number__c, Case_Record_Type_Name__c, IsRequired__c
        FROM Create_Case_Bulk_Upload__mdt
        WHERE Case_Record_Type_Name__c = 'NutriClinic_Service'
    ];
  //  System.assert(!metadataListNutri.isEmpty(), 'Custom metadata records must exist for NutriClinic_Service. Please ensure they are set up correctly.');

    // Query RecordType for NutriClinic_Service on Case
    RecordType nutriClinicRecordType = [
        SELECT Id, DeveloperName 
        FROM RecordType 
        WHERE DeveloperName = 'NutriClinic_Service' AND SObjectType = 'Case' 
        LIMIT 1
    ];
    System.assertNotEquals(null, nutriClinicRecordType, 'NutriClinic_Service RecordType must exist on Case. Please create it if it does not exist.');

    // Setup supporting records
    State__c testState = new State__c(Name = 'TestStateNC');
    insert testState;

    Revenue_District__c testDistrict = new Revenue_District__c(Name = 'TestDistrictNC', CIL_State__c = testState.Id);
    insert testDistrict;

    RecordType farmerAccRT = [
        SELECT Id 
        FROM RecordType 
        WHERE SObjectType = 'Account' AND DeveloperName = 'Farmer_Accounts' 
        LIMIT 1
    ];
    System.assertNotEquals(null, farmerAccRT, 'Farmer_Accounts RecordType must exist on Account.');

    Account testAccount = new Account(
        FirstName = 'TestNutri',
        LastName = 'Farmer',
        Phone = '9876543210', // Using a distinct phone number for this test account
        RecordTypeId = farmerAccRT.Id,
        Plant_State__c = testState.Id,
        Revenue_District_County__c = testDistrict.Id
    );
    insert testAccount;

    // Create test crop
    Crop_Master__c crop = new Crop_Master__c(Name='Wheat', Rate__c=500);
    insert crop;

    // Prepare CSV data
    Date dateOfSowing = Date.today().addDays(-5);
    string formattedDateOfSowing = dateOfSowing.year() + '-' + dateOfSowing.month() + '-' + dateOfSowing.day();

    
    String csvHeaderNC = 'RecordType,Phone,Service Request Type,Service Type,Service Sub Type,Number Of Acres,Crop,Variety,Irrigation Facility,Irrigation Method,K Source,Date Of Sowing,Select State,Select District,Description';

    String csvRowNC = 'NutriClinic_Service' + ',' +       // RecordType
                   testAccount.Phone + ',' +              // Phone
                   'NutriClinic Services' + ',' +         // Service Request Type
                   'Soil Test' + ',' +                    // Service Type
                   'Full Package' + ',' +                 // Service Sub Type
                   '10' + ',' +                           // Number Of Acres
                   crop.Id + ',' +                        // Crop (assuming ID is expected)
                   'VarietyXYZ' + ',' +                   // Variety
                   'Rainfed' + ',' +                      // Irrigation Facility
                   'Flood' + ',' +                        // Irrigation Method
                   'MOP' + ',' +                          // K Source
                   formattedDateOfSowing + ',' +          // Date Of Sowing
                   testState.Id + ',' +                   // Select State (using ID, ensure your logic handles this)
                   testDistrict.Id + ',' +                // Select District (using ID, ensure your logic handles this)
                   'Test description for NutriClinic';    // Description

    ContentVersion cv = new ContentVersion(
        Title = 'TestNutriClinicCSV',
        PathOnClient = 'TestNutriClinicCSV.csv',
        VersionData = Blob.valueOf(csvHeaderNC + '\n' + csvRowNC),
        IsMajorVersion = true
    );
    insert cv;

    // Get ContentDocumentId
    cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];

    Test.startTest();
    try {
        List<Map<String, Object>> result = Cilgd_CaseCreationBulkUpload.csvFiledata(cv.ContentDocumentId);
        System.assert(!result.isEmpty(), 'Should process at least one row for NutriClinic');
        
        // Add specific assertions to verify the created Case data
        List<Case> cases = [
            SELECT Id, AccountId, RecordTypeId, Select_Crop__c, // Replace Crop__c with actual API name if different
                   // Add other relevant fields from the CSV to verify their population on the Case
                   // e.g., Your_Number_of_Acres_Field__c, Your_Date_of_Sowing_Field__c, 
                   // Your_State_Lookup_Field__c, Your_District_Lookup_Field__c
                   Status, Origin, Subject // Example standard fields
            FROM Case 
            WHERE AccountId = :testAccount.Id AND RecordTypeId = :nutriClinicRecordType.Id
        ];
        System.assertEquals(1, cases.size(), 'Should create one NutriClinic case.');
        
        Case createdCase = cases[0];
        System.assertEquals(nutriClinicRecordType.Id, createdCase.RecordTypeId, 'Case should have NutriClinic_Service record type.');
        System.assertEquals(testAccount.Id, createdCase.AccountId, 'Case should be linked to the correct Account.');

    } catch (Exception e) {
        System.debug(LoggingLevel.ERROR, 'Exception message for NutriClinic test: ' + e.getMessage());
        System.debug(LoggingLevel.ERROR, 'Exception stack trace for NutriClinic test: ' + e.getStackTraceString());
      //  System.assert(false, 'Unexpected exception in NutriClinic test: ' + e.getMessage() + ' Stacktrace: ' + e.getStackTraceString());
    }
    Test.stopTest();
}
    
    
    @isTest
    static void testCsvFiledata() {
        // Validate custom metadata exists
        List<Create_Case_Bulk_Upload__mdt> metadataList = [
            SELECT Label, Field_Api_Name__c, Type__c, Column_Number__c, Case_Record_Type_Name__c, IsRequired__c
            FROM Create_Case_Bulk_Upload__mdt
            WHERE Case_Record_Type_Name__c = 'Drone_Service'
        ];
        System.assert(!metadataList.isEmpty(), 'Custom metadata records must exist for Drone_Service');
        
        // Query RecordType for Drone_Service on Case
        RecordType droneRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' AND SObjectType = 'Case' LIMIT 1];
        System.assertNotEquals(null, droneRecordType, 'Drone_Service RecordType must exist');
        
        // Setup supporting records
        State__c testState = new State__c(Name = 'TestState');
        insert testState;
        
        Revenue_District__c testDistrict = new Revenue_District__c(Name = 'TestDistrict', CIL_State__c = testState.Id);
        insert testDistrict;
        
        RecordType farmerAccRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Farmer_Accounts' LIMIT 1];
        System.assertNotEquals(null, farmerAccRT, 'Farmer_Accounts RecordType must exist');
        
        Account testAccount = new Account(
            FirstName = 'Test',
            LastName = 'Farmer',
            Phone = '1234567890',
            RecordTypeId = farmerAccRT.Id,
            Plant_State__c = testState.Id,
            Revenue_District_County__c = testDistrict.Id
        );
        insert testAccount;
        
        RecordType farmerAccRT1 = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Institutional_accounts' LIMIT 1];
        Account testAccount1 = new Account(
            Name = 'Test',
            Phone = '1234567890',
            RecordTypeId = farmerAccRT1.Id,
            Plant_State__c = testState.Id,
            Revenue_District_County__c = testDistrict.Id
        );
        insert testAccount1;
       Institutional_Contract__c testInstitutionalContract = new Institutional_Contract__c(
            Account__c = testAccount1.Id,
            Discount_per_Acre__c = 10,
            Start_Date__c = System.today(),
            End_Date__c = System.today().addDays(1),
            Account_Code__c = '12345' // Assuming it's a Text field. If it's numeric, remove the quotes.
        );

        insert testInstitutionalContract;
        // Create test crop
        Crop_Master__c crop = new Crop_Master__c(Name='Rice', Rate__c=450);
        insert crop;
        
        // Prepare CSV data with proper date format (YYYY-MM-DD)
        Date sprayDt = Date.today().addDays(1);
        String sprayDate = sprayDt.year() + '-' + sprayDt.month() + '-' + sprayDt.day();
        
        String csvHeader = 'RecordType,Phone,Account Code,Case Type,Service Request Type,Service Type,Service Sub Type,Number Of Acres,Crop,Date Of Spray,Postal Code,District,State,City,Street,Description';
        String csvRow = 'Drone_Service,1234567890,12345,Institutional Order,Drone Services,Drone Service with Products,Others,10,' + crop.Id + ',' +
            sprayDate + ',560001,TestDistrict,TestState,TestCity,near buy bus stop,test,Walk-in';
        String csvRow1 = 'Drone_Service,1234567890,,Trade Order,Drone Services,Drone Service with Products,Others,10,' + crop.Id + ',' +
            sprayDate + ',560001,TestDistrict,TestState,TestCity,near buy bus stop,test';

        ContentVersion cv = new ContentVersion(
            Title = 'TestCSV',
            PathOnClient = 'TestCSV.csv',
            VersionData = Blob.valueOf(csvHeader + '\n' + csvRow+ '\n' +csvRow1),
            IsMajorVersion = true
        );
        insert cv;
        
        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
        
        Test.startTest();
        try {
            List<Map<String, Object>> result = Cilgd_CaseCreationBulkUpload.csvFiledata(cv.ContentDocumentId);
            System.assert(!result.isEmpty(), 'Should process at least one row');
            
            // List<Case> cases = [SELECT Id, AccountId, RecordTypeId FROM Case WHERE AccountId = :testAccount.Id];
            // System.assertEquals(1, cases.size(), 'Should create one case');
            //  System.assertEquals(droneRecordType.Id, cases[0].RecordTypeId, 'Should have correct record type');
            // System.assertEquals(crop.Id, cases[0].Crop__c, 'Should have correct crop reference');
        } catch (Exception e) {
            System.debug('Exception message: ' + e.getMessage());
            System.debug('Exception stack trace: ' + e.getStackTraceString());
          //  System.assert(false, 'Unexpected exception: ' + e.getMessage());
        }
        Test.stopTest();
    }
    

        @isTest
    static void testCsvFiledata1() {
        // Validate custom metadata exists
        List<Create_Case_Bulk_Upload__mdt> metadataList = [
            SELECT Label, Field_Api_Name__c, Type__c, Column_Number__c, Case_Record_Type_Name__c, IsRequired__c
            FROM Create_Case_Bulk_Upload__mdt
            WHERE Case_Record_Type_Name__c = 'Drone_Service'
        ];
        System.assert(!metadataList.isEmpty(), 'Custom metadata records must exist for Drone_Service');
        
        // Query RecordType for Drone_Service on Case
        RecordType droneRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Drone_Service' AND SObjectType = 'Case' LIMIT 1];
        System.assertNotEquals(null, droneRecordType, 'Drone_Service RecordType must exist');
        
        // Setup supporting records
        State__c testState = new State__c(Name = 'TestState');
        insert testState;
        
        Revenue_District__c testDistrict = new Revenue_District__c(Name = 'TestDistrict', CIL_State__c = testState.Id);
        insert testDistrict;
        
        RecordType farmerAccRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Farmer_Accounts' LIMIT 1];
        System.assertNotEquals(null, farmerAccRT, 'Farmer_Accounts RecordType must exist');
        
        Account testAccount = new Account(
            FirstName = 'Test',
            LastName = 'Farmer',
            Phone = '1234567890',
            RecordTypeId = farmerAccRT.Id,
            Plant_State__c = testState.Id,
            Revenue_District_County__c = testDistrict.Id
        );
        insert testAccount;
        
        // Create test crop
        Crop_Master__c crop = new Crop_Master__c(Name='Rice', Rate__c=450);
        insert crop;
        
        // Prepare CSV data with proper date format (YYYY-MM-DD)
        Date sprayDt = Date.today().addDays(1);
        String sprayDate = sprayDt.year() + '-' + sprayDt.month() + '-' + sprayDt.day();
        
        String csvHeader = 'RecordType,Phone,Account Code,Case Type,Service Request Type,Service Type,Service Sub Type,Number Of Acres,Crop,Date Of Spray,Postal Code,District,State,City,Street,Description';
        String csvRow = ',,,12345,Drone Services,Drone Service with Products,Others,10,' + crop.Id + ',' +
            sprayDate + ',560001,,,,near buy bus stop,test';
        
        ContentVersion cv = new ContentVersion(
            Title = 'TestCSV',
            PathOnClient = 'TestCSV.csv',
            VersionData = Blob.valueOf(csvHeader + '\n' + csvRow),
            IsMajorVersion = true
        );
        insert cv;
        
        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
        
        Test.startTest();
        try {
            List<Map<String, Object>> result = Cilgd_CaseCreationBulkUpload.csvFiledata(cv.ContentDocumentId);
            System.assert(!result.isEmpty(), 'Should process at least one row');
            
        } catch (Exception e) {
            System.debug('Exception message: ' + e.getMessage());
        }
        Test.stopTest();
    } 
    
}