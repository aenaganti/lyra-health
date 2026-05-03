/**
 * fflib domain for the Verification_Event__e subscriber trigger.
 * Delegates compliance task creation to ComplianceTaskService.
 */
public with sharing class VerificationEventHandler extends fflib_SObjectDomain {
    public VerificationEventHandler(List<SObject> records) {
        super(records, Verification_Event__e.SObjectType);
        Configuration.disableTriggerCRUDSecurity();
    }

    public override void onAfterInsert() {
        List<Verification_Event__e> events = new List<Verification_Event__e>();
        for (SObject record : Records) {
            events.add((Verification_Event__e) record);
        }
        ComplianceTaskService.createComplianceTasks(events);
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> sObjectList) {
            return new VerificationEventHandler(sObjectList);
        }
    }
}