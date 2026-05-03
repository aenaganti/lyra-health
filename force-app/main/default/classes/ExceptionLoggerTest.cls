@IsTest
private class ExceptionLoggerTest {
    private static void clearLoggerMock() {
        Application.Service.clearMock(IExceptionLogger.class);
    }

    @IsTest
    static void application_service_returnsExceptionLogger() {
        clearLoggerMock();
        Object svc = Application.Service.newInstance(IExceptionLogger.class);
        System.assert(svc instanceof ExceptionLogger);
    }

    @IsTest
    static void logException_emptyList_doesNotThrow() {
        clearLoggerMock();
        IExceptionLogger logger = Application.newExceptionLogger();
        logger.logException(new List<Exception_Event__e>());
        logger.logException((List<Exception_Event__e>) null);
    }

    @IsTest
    static void mock_setMock_routesNewInstanceToMock() {
        clearLoggerMock();
        ExceptionLoggerMock mock = new ExceptionLoggerMock();
        Application.Service.setMock(IExceptionLogger.class, mock);

        Exception_Event__e evt = new Exception_Event__e();
        evt.Alert_Type__c = 'LOW';
        evt.Class_Name__c = 'MockTest';
        evt.Error_Message__c = 'x';
        evt.Type__c = 'T';

        Application.newExceptionLogger().logException(new List<Exception_Event__e>{ evt });

        System.assertEquals(1, mock.listCallCount);
        System.assertEquals(1, mock.lastBatch.size());
        System.assertEquals('MockTest', mock.lastBatch[0].Class_Name__c);
        clearLoggerMock();
    }

    @IsTest
    static void integration_exception_publishesAndSubscriberPersists() {
        clearLoggerMock();
        IExceptionLogger logger = Application.newExceptionLogger();
        Exception ex;
        try {
            Integer x = 1 / 0;
        } catch (Exception caught) {
            ex = caught;
        }

        Test.startTest();
        logger.logException(
            null,
            ex,
            'HIGH',
            'ExceptionLoggerTest_Int',
            'integration_exception',
            UserInfo.getUserId()
        );
        Test.getEventBus().deliver();
        Test.stopTest();

        Exception_Log__c row = [
            SELECT Class_Name__c, Method_Name__c, Type__c, Alert_Type__c
            FROM Exception_Log__c
            WHERE Class_Name__c = 'ExceptionLoggerTest_Int'
            LIMIT 1
        ];
        System.assertEquals('integration_exception', row.Method_Name__c);
        System.assertEquals('HIGH', row.Alert_Type__c);
    }

    @IsTest
    static void buildExceptionEvent_truncatesLongStrings() {
        clearLoggerMock();
        IExceptionLogger logger = Application.newExceptionLogger();
        String longMsg = repeatChar(40000);
        String longRecordKey = repeatChar(30);
        Exception_Event__e evt = logger.buildExceptionEvent(
            longRecordKey,
            null,
            1,
            longMsg,
            longMsg,
            longMsg,
            repeatChar(120),
            longMsg,
            longMsg,
            UserInfo.getUserId(),
            longMsg
        );
        System.assertEquals(18, evt.Record_Id__c.length());
        System.assertEquals(32768, evt.Error_Message__c.length());
        System.assertEquals(32768, evt.Stack_Trace__c.length());
        System.assertEquals(255, evt.Type__c.length());
        System.assertEquals(100, evt.Alert_Type__c.length());
        System.assertEquals(255, evt.Class_Name__c.length());
        System.assertEquals(255, evt.Method_Name__c.length());
        System.assertEquals(18, evt.User_Id__c.length());
        System.assertEquals(32768, evt.Payload__c.length());
    }

    private static String repeatChar(Integer len) {
        List<String> parts = new List<String>();
        for (Integer i = 0; i < len; i++) {
            parts.add('M');
        }
        return String.join(parts, '');
    }

    private class ExceptionLoggerMock implements IExceptionLogger {
        public Integer listCallCount = 0;
        public List<Exception_Event__e> lastBatch;

        public void logException(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
        }

        public void logException(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            String recordId,
            Exception ex,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(List<Exception_Event__e> exceptionEvents) {
            listCallCount++;
            lastBatch = exceptionEvents;
        }

        public void logException(
            Database.SaveResult saveResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.SaveResult> saveResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.SaveResult> saveResults,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
        }

        public void logException(
            Database.UpsertResult upsertResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.UpsertResult> upsertResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            Database.DeleteResult deleteResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.DeleteResult> deleteResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            List<Database.Error> errors,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
            return null;
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            List<Database.Error> errors,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
            return null;
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
            return null;
        }
    }
}