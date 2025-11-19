//***************************************************************************************************************//
//Name       :  CreateCaseController
//Description:  Create the case lwc component based on the record types used in the fsl mobile app 
//Created By :  Vijay Kumar
//Date       :  Dec 26 2024
//**************************************************************************************************************//
/*Developer             Date                JIRA                Description
* Vinayaka            06-Dec-2022         PCRM-14952          Added changes for Program Details exception module 
*/
public without sharing class CreateCaseController {
    
    /**************************************************************************************
* @Description  :  Get the record types which is required 
* @Param        :  getCaseRecordType
* @Return       :  string
* Created By    :  Vijay Kumar
* Date          :  26 Dec 2024
**************************************************************************************/ 
    @AuraEnabled(cacheable=true)
    public static List<RecordType> getCaseRecordType() {
        try {
            List<String> recordTypeNames = WD_Case_Record_Type__mdt.getInstance('Case_Record_Types').Values__c.split(',');
            List<RecordType> recordTypes = [SELECT Id, Name
                                            FROM RecordType 
                                            WHERE SObjectType = 'Case' 
                                            AND DeveloperName IN :recordTypeNames
                                            ORDER BY Name ASC];
            return recordTypes;
        } catch (Exception e) {
            return new List<RecordType>();
        }
    }
    
    /**************************************************************************************
* @Description  : to get the controlling and dependent picklist from the custom metadata
* @Param        :  getPicklistValuesByRecordType
* @Return       :  String
* Created By    :  Vijay Kumar
* Date          :  26 Dec 2024
**************************************************************************************/ 
    
    @AuraEnabled(cacheable=true)
    public static List<String> getPicklistValuesByRecordType(String recordTypeLabel, String selectedControllingValue) {
        try {
            System.debug(recordTypeLabel);
            System.debug(selectedControllingValue);
            List<String> dependentValues = new List<String>();
            for (Picklist_Mapping__mdt mapping : [SELECT Dependent_Picklist_Values__c
                                                  FROM Picklist_Mapping__mdt
                                                  WHERE Label = :recordTypeLabel 
                                                  AND Controlling_Picklist_Values__c = :selectedControllingValue]) {
                                                      if (mapping.Dependent_Picklist_Values__c != null) {
                                                          dependentValues.addAll(mapping.Dependent_Picklist_Values__c.split(','));
                                                      }
                                                  }
            return dependentValues;
        } catch (Exception e) {
            System.debug('Error in getPicklistValuesByRecordType: ' + e.getMessage());
            return new List<String>();
        }
    }
    
    /**************************************************************************************
* @Description  :  Creating the case by the data filled by the user 
* @Param        :  createCase
* @Return       :  recordId
* Created By    :  Vijay Kumar
* Date          :  26 Dec 2024
**************************************************************************************/ 
    
    @AuraEnabled
    public static String createCase(
        Id RecordTypeId, Id AccountId, Id AssetId, Id ServiceTerritory, Id NutriClinicAccount, Id CropId,
        String ServiceRequestType, String ServiceType, String ServiceSubType, 
        String ServiceIssueType, Date DateOfSpray,
        Decimal NumberOfAcres, String PostalCode, String State, String StateStr, String District, String DistrictStr,
        String City, String Street, String Description, Double longi, Double lat, String ksource, String irrigationMethod, String irrigationFacility, Date dateOfSowing, String variety, 
    Boolean rewardPoints, String concern, String issueAnalysis) {
        System.debug(rewardPoints);
            System.debug(DistrictStr);
                System.debug(District);
            try {
                if(rewardPoints == null){
                    rewardPoints = false;
                }
                
                System.debug(rewardPoints);
                Case newCase = new Case();
                
                newCase.RecordTypeId = RecordTypeId;
                newCase.AccountId = AccountId;
                newCase.AssetId = AssetId;
                newCase.Select_Crop__c = CropId;
                newCase.Description = Description;
                newCase.NutriClinic_Account__c = NutriClinicAccount;
                newCase.Service_Territory__c = ServiceTerritory;
                newCase.Service_Request_Type__c = ServiceRequestType;
                newCase.Service_Type__c = ServiceType;
                newCase.Service_Sub_Type__c = ServiceSubType;
                newCase.Service_Issue_Type__c = ServiceIssueType;
                newCase.Date_of_Spray__c = DateOfSpray;
                newCase.No_Of_Acres__c = NumberOfAcres;
                newCase.Postal_Code__c = PostalCode;
                newCase.Case_State__c = State;
                newCase.State__c = StateStr;
                newCase.Case_District__c = District;
                newCase.District__c = DistrictStr;
                newCase.City__c = City;
                newCase.Street__c = Street;
                newCase.Priority = 'Medium';
                newCase.Origin = 'FSL App';
                newCase.Status = 'Created';
                newCase.Map_Lat_Long__Longitude__s = longi;
                newCase.Map_Lat_Long__Latitude__s = lat;
                newCase.K_Source__c = ksource;
                newCase.Irrigation_Facility__c = irrigationFacility;
                newCase.Irrigation_Method__c = irrigationMethod;
                newCase.Date_of_Sowing__c = dateOfSowing;
                newCase.Variety__c = variety;
                newCase.Redeem_Reward_Points__c = rewardPoints;
                newCase.Concern__c=concern;
                newCase.Issue_Analys__c = issueAnalysis;
                system.debug('ServiceRequestType'+ServiceRequestType);
                if(ServiceRequestType=='Drone Services'){
                    newCase.Case_Type__c='Trade Order';
                }
                insert newCase;
                System.debug(newCase.Id);
                return newCase.Id;
                
            } catch (Exception e) {
                System.debug('Error while creating Case: ' + e.getMessage());
                System.debug('Stack Trace: ' + e.getStackTraceString());
                throw new AuraHandledException('Failed to create case: ' + e.getMessage());
            }
        }
    
  
}