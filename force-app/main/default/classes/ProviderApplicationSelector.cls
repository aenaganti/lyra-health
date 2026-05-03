/**
 * All SOQL for Provider_Application__c lives here.
 * Extends fflib_SObjectSelector so queries inherit field-level security enforcement,
 * automatic field list building, and consistent ordering.
 */
public with sharing class ProviderApplicationSelector extends fflib_SObjectSelector {
    public Schema.SObjectType getSObjectType() {
        return Provider_Application__c.SObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            Provider_Application__c.Id,
            Provider_Application__c.NPI_Number__c,
            Provider_Application__c.First_Name__c,
            Provider_Application__c.Last_Name__c,
            Provider_Application__c.Email__c,
            Provider_Application__c.Status__c,
            Provider_Application__c.Risk_Tier__c,
            Provider_Application__c.Verification_ID__c,
            Provider_Application__c.License_Active__c,
            Provider_Application__c.Account__c
        };
    }

    public List<Provider_Application__c> selectByIds(Set<Id> ids) {
        return (List<Provider_Application__c>) selectSObjectsById(ids);
    }
}