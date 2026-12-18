using './main.bicep'

// Bootstrap input for azd provider initialization. preProvision regenerates
// this file from main.bicepparam for the selected environment before deployment.
param environmentName = readEnvironmentVariable('AZURE_ENV_NAME', 'dev')
param location = readEnvironmentVariable('AZURE_LOCATION', 'eastus2')
param principalId = readEnvironmentVariable('AZURE_PRINCIPAL_ID', '')
param modelDeploymentList = []
param containerAppsList = []
param databaseContainersList = []
param storageAccountContainersList = []
param vmAdminPassword = readEnvironmentVariable('VM_ADMIN_PASSWORD', '')
