// Inserts one sample Exception_Log__c row (for local testing / demos).
// Run: sf apex run --file scripts/apex/createSampleExceptionLog.apex
// Or: VS Code → SFDX: Execute Anonymous Apex with Editor Contents

Exception_Log__c log = new Exception_Log__c(
    Alert_Type__c = 'MEDIUM',
    Class_Name__c = 'SampleScript',
    Error_Message__c = 'Sample exception log created by scripts/apex/createSampleExceptionLog.apex',
    Line_Number__c = 99,
    Method_Name__c = 'createSample',
    Nested_Exception__c = null,
    Payload__c = '{"source":"anonymous apex","demo":true}',
    Record_Id__c = null,
    Stack_Trace__c = 'SampleScript.createSample at line 99',
    Type__c = 'DemoException',
    User_Id__c = UserInfo.getUserId()
);

insert log;

System.debug(LoggingLevel.INFO, 'Inserted Exception_Log__c Id=' + log.Id);
