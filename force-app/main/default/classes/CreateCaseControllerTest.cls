@isTest
private class CreateCaseControllerTest {
    
    static testMethod void testGetCaseRecordType() {
        // Query existing RecordType instead of inserting
        Test.startTest();
        List<RecordType> result = CreateCaseController.getCaseRecordType();
        Test.stopTest();
        
        System.assertNotEquals(0, result.size(), 'Record types should be returned');
    }
    
    static testMethod void testGetPicklistValuesByRecordType() {
        // Simulating metadata response
        Test.startTest();
        List<String> picklistValues = CreateCaseController.getPicklistValuesByRecordType('Test Record Type', 'ControlValue');
        Test.stopTest();
        
        // Validate the response
        System.assertNotEquals(null, picklistValues, 'Picklist values should not be null');
    }
    
    static testMethod void testCreateCase() {
        //Setup Test Data
        Account testAccount = new Account(Name = 'Test Account1');
        insert testAccount;
        
        Asset testAsset = new Asset(Name = 'Test Asset1', AccountId = testAccount.Id);
        insert testAsset;
        
        // Get an existing RecordType instead of inserting
        RecordType rt = [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Asset_Issue' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGeneratorCases());
        Test.startTest();
        String caseId = CreateCaseController.createCase(
            rt.Id, testAccount.Id, testAsset.Id, null, null, null, 
            'None', 'Drone Maintenance', null, 
            null, null, 
            null, null, null, null, 
            null, null, null, null, 'Test Description', null, null, null, null, null, null, null, null,null
        );
        Test.stopTest();
        
        
        // Validate case creation
        System.assertNotEquals(null, caseId, 'Case ID should not be null');
        Case insertedCase = [SELECT Id, Status, Origin FROM Case WHERE Id = :caseId LIMIT 1];
        //System.assertEquals('Created', insertedCase.Status, 'Case Status should be Created');
        System.assertEquals('FSL App', insertedCase.Origin, 'Case Origin should be FSL App');
    }
}