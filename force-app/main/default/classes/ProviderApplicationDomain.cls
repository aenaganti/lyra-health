/**
 * fflib domain for Provider_Application__c.
 * Keeps all business rule enforcement on this object in one place.
 * On after insert, enqueues async verification — passing only record IDs to avoid
 * serialising full SObject graphs into the Queueable heap.
 */
public with sharing class ProviderApplicationDomain extends fflib_SObjectDomain {
    public ProviderApplicationDomain(List<SObject> records) {
        super(records, Provider_Application__c.SObjectType);
    }

    public override void onAfterInsert() {
        List<Id> ids = new List<Id>();
        for (SObject record : Records) {
            ids.add(record.Id);
        }
        if (!ids.isEmpty()) {
            System.enqueueJob(new ProviderVerificationQueueable(ids, 0));
        }
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> sObjectList) {
            return new ProviderApplicationDomain(sObjectList);
        }
    }
}