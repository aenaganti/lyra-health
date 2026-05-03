/**
 * Persists Exception_Log__c rows from Exception_Event__e platform event payloads.
 * Choose either all-or-nothing (Unit of Work) or partial row success (Database.insert allOrNone=false).
 */
public with sharing class ExceptionEventsService {
    /**
     * Registers one Exception_Log__c per event and commits a single transaction via fflib Unit of Work.
     * Any DML failure rolls back the entire batch.
     */
    public static void persistFromEventsAllOrNothing(List<Exception_Event__e> events) {
        if (events == null || events.isEmpty()) {
            return;
        }
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ Exception_Log__c.SObjectType }
        );
        for (Exception_Event__e evt : events) {
            uow.registerNew(toLog(evt));
        }
        uow.commitWork();
    }

    /**
     * Inserts logs in one DML call with per-row success. Failed rows do not roll back successful inserts.
     */
    public static List<Database.SaveResult> persistFromEventsAllowPartialSuccess(
        List<Exception_Event__e> events
    ) {
        if (events == null || events.isEmpty()) {
            return new List<Database.SaveResult>();
        }
        List<Exception_Log__c> logs = new List<Exception_Log__c>();
        for (Exception_Event__e evt : events) {
            logs.add(toLog(evt));
        }
        return Database.insert(logs, false);
    }

    private static Exception_Log__c toLog(Exception_Event__e evt) {
        return new Exception_Log__c(
            Alert_Type__c = evt.Alert_Type__c,
            Class_Name__c = evt.Class_Name__c,
            Error_Message__c = evt.Error_Message__c,
            Line_Number__c = evt.Line_Number__c,
            Method_Name__c = evt.Method_Name__c,
            Nested_Exception__c = evt.Nested_Exception__c,
            Payload__c = evt.Payload__c,
            Record_Id__c = evt.Record_Id__c,
            Stack_Trace__c = evt.Stack_Trace__c,
            Type__c = evt.Type__c,
            User_Id__c = evt.User_Id__c
        );
    }
}