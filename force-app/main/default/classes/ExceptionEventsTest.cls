@IsTest
private class ExceptionEventsTest {
    @IsTest
    static void trigger_deliversEventAndCreatesExceptionLog() {
        Exception_Event__e evt = sampleEvent('trigger-deliver', 'ExceptionEventsTest_TriggerDeliver');

        Test.startTest();
        EventBus.publish(new List<Exception_Event__e>{ evt });
        Test.getEventBus().deliver();
        Test.stopTest();

        Exception_Log__c logRow = [
            SELECT
                Alert_Type__c,
                Class_Name__c,
                Error_Message__c,
                Method_Name__c,
                Type__c
            FROM Exception_Log__c
            WHERE Class_Name__c = 'ExceptionEventsTest_TriggerDeliver'
            LIMIT 1
        ];
        System.assertEquals('AlertT', logRow.Alert_Type__c);
        System.assertEquals('ExceptionEventsTest_TriggerDeliver', logRow.Class_Name__c);
        System.assertEquals('trigger-deliver', logRow.Error_Message__c);
        System.assertEquals('MyType', logRow.Type__c);
        System.assertEquals('doWork', logRow.Method_Name__c);
    }

    @IsTest
    static void service_persistAllOrNothing_insertsLogs() {
        List<Exception_Event__e> events = new List<Exception_Event__e>{
            sampleEvent('all-or-nothing-1', 'ExceptionEventsTest_AllOrNothing'),
            sampleEvent('all-or-nothing-2', 'ExceptionEventsTest_AllOrNothing')
        };

        Test.startTest();
        ExceptionEventsService.persistFromEventsAllOrNothing(events);
        Test.stopTest();

        System.assertEquals(
            2,
            [
                SELECT COUNT()
                FROM Exception_Log__c
                WHERE Class_Name__c = 'ExceptionEventsTest_AllOrNothing'
            ]
        );
    }

    @IsTest
    static void service_persistAllowPartialSuccess_returnsSaveResults() {
        List<Exception_Event__e> events = new List<Exception_Event__e>{
            sampleEvent('partial-1', 'ExceptionEventsTest_Partial'),
            sampleEvent('partial-2', 'ExceptionEventsTest_Partial')
        };

        Test.startTest();
        List<Database.SaveResult> results = ExceptionEventsService.persistFromEventsAllowPartialSuccess(
            events
        );
        Test.stopTest();

        System.assertEquals(2, results.size());
        for (Database.SaveResult sr : results) {
            System.assert(sr.isSuccess(), sr.getErrors().toString());
        }
        System.assertEquals(
            2,
            [SELECT COUNT() FROM Exception_Log__c WHERE Class_Name__c = 'ExceptionEventsTest_Partial']
        );
    }

    private static Exception_Event__e sampleEvent(String message, String classNameForQuery) {
        Exception_Event__e evt = new Exception_Event__e();
        evt.Alert_Type__c = 'AlertT';
        evt.Class_Name__c = classNameForQuery;
        evt.Error_Message__c = message;
        evt.Line_Number__c = 42;
        evt.Method_Name__c = 'doWork';
        evt.Nested_Exception__c = null;
        evt.Payload__c = '{}';
        evt.Record_Id__c = null;
        evt.Stack_Trace__c = 'at line 1';
        evt.Type__c = 'MyType';
        evt.User_Id__c = UserInfo.getUserId();
        return evt;
    }
}