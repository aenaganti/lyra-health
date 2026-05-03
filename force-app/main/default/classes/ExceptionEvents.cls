/**
 * Domain for Exception_Event__e subscriber trigger. Delegates persistence to ExceptionEventsService.
 */
public with sharing class ExceptionEvents extends fflib_SObjectDomain {
    public ExceptionEvents(List<SObject> sObjectList) {
        super(sObjectList, Exception_Event__e.SObjectType);
        // Subscriber runs on the event object; CRUD checks on __e are not meaningful for log persistence.
        Configuration.disableTriggerCRUDSecurity();
    }

    public override void onAfterInsert() {
        List<Exception_Event__e> events = castEvents(Records);
        ExceptionEventsService.persistFromEventsAllOrNothing(events);
        // Switch to partial success when per-row isolation is required:
        // ExceptionEventsService.persistFromEventsAllowPartialSuccess(events);
    }

    private static List<Exception_Event__e> castEvents(List<SObject> rows) {
        List<Exception_Event__e> out = new List<Exception_Event__e>();
        for (SObject row : rows) {
            out.add((Exception_Event__e) row);
        }
        return out;
    }

    public class Constructor implements fflib_SObjectDomain.IConstructable {
        public fflib_SObjectDomain construct(List<SObject> sObjectList) {
            return new ExceptionEvents(sObjectList);
        }
    }
}