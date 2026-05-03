trigger ProviderApplicationTrigger on Provider_Application__c(after insert) {
    fflib_SObjectDomain.triggerHandler(ProviderApplicationDomain.class);
}