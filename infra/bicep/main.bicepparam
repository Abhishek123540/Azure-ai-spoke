using './main.bicep'

// Edit this file for deployment configuration. Run azd provision from the
// repository root. The hooks compose a separate azd.bicepparam for deployment.
// For direct resource-group deployments, pass this file to az deployment group create.

// Choose a region that supports the selected services and model deployments.
var deploymentLocation = 'eastus2'

// ----------------------------------------------------------------------
// Deployment identity, regions and resource groups
// ----------------------------------------------------------------------
// Choose deploymentLocation for your workload. azd provides the selected
// environment name and principal ID. For direct Azure CLI use, set principalId.
// Resource-group overrides may be set explicitly or use azd's bound destinations.
param environmentName = readEnvironmentVariable('AZURE_ENV_NAME', 'dev')
param location = deploymentLocation
param principalId = readEnvironmentVariable('AZURE_PRINCIPAL_ID', '')
param principalType = 'User'
param applicationResourceGroupName = readEnvironmentVariable('AZURE_APP_RESOURCE_GROUP', '')
param networkResourceGroupName = readEnvironmentVariable('AZURE_NETWORK_RESOURCE_GROUP', '')
param cosmosLocation = deploymentLocation // Override if Cosmos DB uses another region.
param searchServiceLocation = ''
param speechServiceLocation = ''
param privateEndpointLocation = ''
param privateEndpointResourceGroupName = ''
param deploymentTags = {}
param applicationId = readEnvironmentVariable('AGENTLZ_APP_ID', 'agent-lz-default')
param appConfigLabel = 'agent-lz'

// ----------------------------------------------------------------------
// Resource naming
// ----------------------------------------------------------------------
// Empty resource names use the template's deterministic CAF or legacy naming.
// Uncomment either advanced override only if a fixed token or cloud suffix is required.
// param resourceToken = 'your-unique-token'
// param acrDnsSuffix = 'azurecr.io'
param resourceNamingMode = 'caf'
param cafWorkloadName = ''
param cafEnvironmentName = ''
param cafRegionName = ''
param cafInstance = '001'
param aiFoundryAccountName = ''
param aiFoundryProjectName = ''
param aiFoundryStorageAccountName = ''
param aiFoundrySearchServiceName = ''
param aiFoundryCosmosDbName = ''
param bingSearchName = ''
param appConfigName = ''
param appInsightsName = ''
param containerEnvName = ''
param containerRegistryName = ''
param dbAccountName = ''
param dbDatabaseName = ''
param keyVaultName = ''
param logAnalyticsWorkspaceName = ''
param searchServiceName = ''
param speechServiceName = ''
param storageAccountName = ''
param vnetName = ''

// ----------------------------------------------------------------------
// Component deployment and runtime configuration
// ----------------------------------------------------------------------
// Select the services to deploy. Container Apps require their environment.
param deployAiFoundry = true
param deployAfProject = true
param deployAAfAgentSvc = true
param deployModelDeployments = true
param deployAiFoundrySubnet = true
param aiFoundryDisableLocalAuth = true
param deployGroundingWithBing = false
param deploySearchService = true
param deploySpeechService = false
param speechServiceSku = 'S0'
param deployStorageAccount = true
param deployCosmosDb = false
param deployKeyVault = true
param deployAppConfig = true
param deployAppInsights = true
param deployLogAnalytics = true
param deployContainerRegistry = true
param deployContainerEnv = true
param deployContainerApps = true
param useUAI = false
param useCAppAPIKey = false
param useZoneRedundancy = false
param appRuntimeConfigurationMode = 'appConfig'
param additionalAppConfigurationSettings = [
  { name: 'ORCHESTRATION_HOST', value: 'hosted', label: 'agent-lz' }
  { name: 'APPLICATION_MODE', value: 'conversational', label: 'agent-lz' }
  // Supply the delegated scope configured for the hosted agent.
  { name: 'HOSTED_AGENT_RESOURCE_SCOPE', value: readEnvironmentVariable('HOSTED_AGENT_RESOURCE_SCOPE', ''), label: 'agent-lz' }
  { name: 'DEPLOY_INGESTION_CONTAINER_APP', value: 'false', label: 'agent-lz' }
  { name: 'ENABLE_CHAT_HISTORY', value: 'false', label: 'agent-lz' }
  { name: 'ENABLE_USER_FEEDBACK', value: 'false', label: 'agent-lz' }
  { name: 'ENABLE_PRIVATE_ATTACHMENTS', value: 'false', label: 'agent-lz' }
  // Optional bundled MCP component. Uncomment both settings to configure its selection.
  // { name: 'DEPLOY_AGENT_APP_MCP', value: 'false', label: 'agent-lz' }
  // { name: 'MCP_TOOLSETS', value: '[]', label: 'agent-lz' }
]

// ----------------------------------------------------------------------
// Network topology and existing network
// ----------------------------------------------------------------------
// Set networkIsolation to true for private networking. Supply hub/BYO IDs as needed.
param deploymentMode = 'standalone'
param networkIsolation = false
param allowedIpRanges = []
param useExistingVNet = false
param existingVnetResourceId = ''
param sideBySideDeploy = true
param deploySubnets = true
param deployNsgs = true
param policyManagedPrivateDns = false
param privateEndpointNames = {}
param hubIntegrationHubVnetResourceId = ''
param hubIntegrationEgressNextHopIp = ''
param hubIntegrationExistingRouteTableResourceId = ''
param hubIntegrationCreateHubPeering = true
param hubIntegrationPeeringAllowGatewayTransit = false
param hubIntegrationPeeringUseRemoteGateways = false

// ----------------------------------------------------------------------
// Virtual network and subnet layout
// ----------------------------------------------------------------------
// Nullable firewall subnet flags follow the effective firewall configuration.
param vnetAddressPrefixes = ['192.168.0.0/21']
param agentSubnetName = 'agent-subnet'
param agentSubnetPrefix = '192.168.0.0/24'
param deployAgentSubnet = true
param peSubnetName = 'pe-subnet'
param peSubnetPrefix = '192.168.2.0/26'
param deployPeSubnet = true
param applicationPeSubnetName = 'application-pe-subnet'
param applicationPeSubnetPrefix = '192.168.3.128/26'
param deployApplicationPeSubnet = true
param azureBastionSubnetName = 'AzureBastionSubnet'
param azureBastionSubnetPrefix = '192.168.2.64/26'
param deployAzureBastionSubnet = true
param azureFirewallSubnetName = 'AzureFirewallSubnet'
param azureFirewallSubnetPrefix = '192.168.2.128/26'
param deployAzureFirewallSubnet = null
param azureFirewallManagementSubnetName = 'AzureFirewallManagementSubnet'
param azureFirewallManagementSubnetPrefix = '192.168.3.192/26'
param deployAzureFirewallManagementSubnet = null
param gatewaySubnetName = 'GatewaySubnet'
param gatewaySubnetPrefix = '192.168.2.192/26'
param deployGatewaySubnet = false
param azureAppGatewaySubnetName = 'AppGatewaySubnet'
param azureAppGatewaySubnetPrefix = '192.168.3.0/27'
param deployAppGatewaySubnet = true
param jumpboxSubnetName = 'jumpbox-subnet'
param jumpboxSubnetPrefix = '192.168.3.64/27'
param deployJumpboxSubnet = true
param acaEnvironmentSubnetName = 'aca-environment-subnet'
param acaEnvironmentSubnetPrefix = '192.168.1.0/24'
param deployAcaEnvironmentSubnet = true
param devopsBuildAgentsSubnetName = 'devops-build-agents-subnet'
param devopsBuildAgentsSubnetPrefix = '192.168.3.96/27'
param deployDevopsBuildAgentsSubnet = true
param powerPlatformSubnetName = 'powerplatform-subnet'
param powerPlatformSubnetPrefix = '192.168.4.0/24'
param deployPowerPlatformSubnet = true
param aiGatewaySubnetName = 'ai-gateway-subnet'
param aiGatewaySubnetPrefix = '192.168.5.0/24'
param deployAiGatewaySubnet = true

// ----------------------------------------------------------------------
// Firewall, NAT, Bastion and ingress
// ----------------------------------------------------------------------
// Null component flags use the template's topology-dependent defaults.
param deployAzureFirewall = true
param azureFirewallSku = 'Basic'
param enableFirewallDnsProxy = false
param enableAcsMediaEgress = false
param extendFirewallForJumpboxBootstrap = true
param extendFirewallForAcrTaskBuilds = true
param additionalAcrTaskBuildFqdns = []
param deployNatGateway = null
param existingNatGatewayResourceId = ''
param deployBastion = null
param existingBastionResourceId = ''
param bastionSkuName = 'Standard'
param bastionEnableTunneling = false
param bastionAllowedSourceIPs = []
param publicIngress = { enabled: false }

// ----------------------------------------------------------------------
// Private DNS zone reuse
// ----------------------------------------------------------------------
// Supply full ARM resource IDs to reuse existing zones. Empty values use local creation when applicable.
param existingPrivateDnsZoneCogSvcsResourceId = ''
param existingPrivateDnsZoneOpenAiResourceId = ''
param existingPrivateDnsZoneAiServicesResourceId = ''
param existingPrivateDnsZoneSearchResourceId = ''
param existingPrivateDnsZoneCosmosResourceId = ''
param existingPrivateDnsZoneBlobResourceId = ''
param existingPrivateDnsZoneKeyVaultResourceId = ''
param existingPrivateDnsZoneAppConfigResourceId = ''
param existingPrivateDnsZoneContainerAppsResourceId = ''
param existingPrivateDnsZoneAcrResourceId = ''
param existingPrivateDnsZoneAzureMonitorResourceId = ''
param existingPrivateDnsZoneOmsOpsInsightsResourceId = ''
param existingPrivateDnsZoneOdsOpsInsightsResourceId = ''
param existingPrivateDnsZoneAzureAutomationResourceId = ''
param existingPrivateDnsZoneAppInsightsResourceId = ''
param existingPrivateDnsZoneDurableTaskResourceId = ''
param existingPrivateDnsZonePostgreSqlResourceId = ''
param dnsZoneLinkSuffix = ''

// ----------------------------------------------------------------------
// Observability and service reuse
// ----------------------------------------------------------------------
// For an existing Application Insights component, supply its connection string
// securely via EXISTING_APPLICATION_INSIGHTS_CONNECTION_STRING or az.getSecret().
param enablePrivateLogAnalytics = true
param existingLogAnalyticsWorkspaceResourceId = ''
param existingApplicationInsightsResourceId = ''
param existingApplicationInsightsConnectionString = readEnvironmentVariable('EXISTING_APPLICATION_INSIGHTS_CONNECTION_STRING', '')
param allowMixedObservabilityWorkspaces = false
param aiSearchResourceId = ''
param aiFoundryStorageAccountResourceId = ''
param aiFoundryCosmosDBAccountResourceId = ''
param keyVaultResourceId = ''

// ----------------------------------------------------------------------
// Foundry projects and hosted-agent prerequisites
// ----------------------------------------------------------------------
// Capability host and display-name overrides are optional.
// Hosted agent deployment requires an immutable image digest.
param additionalAiFoundryProjects = []
param aiFoundryAccountCapabilityHostName = ''
param aiFoundryProjectCapabilityHostName = ''
param aiFoundryProjectDisplayName = null
param aiFoundryProjectDescription = null
param aiFoundryStorageSku = 'Standard_LRS'
// azd derives these handoff flags from the selected native application mode.
// The literal flags below also serve direct Azure CLI deployments.
param prepareHostedAgent = false
param deployHostedAgent = false
param grantHostedAgentProjectManager = true
param grantProjectTraceEvaluationReader = false
param grantProjectProtectedTraceContentReader = false
param hostedAgentContainerRegistryResourceId = ''
param hostedAgentContainerRegistryEndpoint = ''
param hostedAgentContainerRegistryRoleAssignmentMode = 'rbac'
param hostedAgent = {
  name: 'agent-app-orchestrator'
  image: 'agent-app-orchestrator'
  version: ''
  startupCommand: 'python -m native.hosted'
  runtime: {
    cpu: '2'
    memory: '4Gi'
  }
  protocols: [
    {
      protocol: 'responses'
      version: '2.0.0'
    }
    {
      protocol: 'invocations'
      version: '1.0.0'
    }
  ]
}

// ----------------------------------------------------------------------
// Foundry IQ retrieval configuration
// ----------------------------------------------------------------------
// Change both the retrieval backend and the relevant knowledge source options as needed.
param enableAgenticRetrieval = false
param retrievalBackend = 'foundry_iq'
param foundryIqPattern = 'azureBlob'
param foundryIqKnowledgeSourceKind = '' // Derived from foundryIqPattern when empty.
param foundryIqApiVersion = '2026-05-01-preview'
param foundryIqKnowledgeRetrievalBillingPlan = 'free'
param knowledgeBaseName = 'knowledge-base'
param knowledgeBaseConnectionName = 'knowledge-base-connection'
param foundryIqKnowledgeSourceName = 'knowledge-base-blob-ks'
param foundryIqSearchIndexName = 'agent-lz-index'
param foundryIqSemanticConfigurationName = 'default'
param foundryIqSourceDataFields = ['id', 'title', 'filepath', 'url', 'content']
param foundryIqSearchFields = ['content']
param foundryIqBaseFilter = ''
param foundryIqSecurityFieldName = 'metadata_security_id'
param foundryIqStorageContainerName = 'documents'
param foundryIqStorageFolderPath = ''
param foundryIqIsAdlsGen2 = false
param foundryIqContentExtractionMode = 'standard'
param foundryIqAiServicesEndpoint = ''
param foundryIqIngestionPermissionOptions = ['rbacScope']
param foundryIqIngestionPermissionOptionsJson = '' // Legacy JSON override; leave empty to use the array above.
param foundryIqFilterAddOnEnabled = false
param foundryIqMaxOutputDocuments = ''

// ----------------------------------------------------------------------
// Model deployments
// ----------------------------------------------------------------------
// Adjust the model names, versions, SKUs and capacity for available regional quota.
param modelDeploymentList = [
  {
    name: 'chat'
    model: {
      format: 'OpenAI'
      name: 'gpt-5-nano'
      version: '2025-08-07'
    }
    sku: {
      name: 'GlobalStandard'
      capacity: 100
    }
    canonical_name: 'CHAT_DEPLOYMENT_NAME'
    apiVersion: '2025-12-01-preview'
  }
  {
    name: 'text-embedding'
    model: {
      format: 'OpenAI'
      name: 'text-embedding-3-large'
      version: '1'
    }
    sku: {
      name: 'GlobalStandard'
      capacity: 100
    }
    canonical_name: 'EMBEDDING_DEPLOYMENT_NAME'
    apiVersion: '2025-01-01-preview'
  }
]

// ----------------------------------------------------------------------
// Container Apps and ACR
// ----------------------------------------------------------------------
// Configure build agent capacity, workload profiles and application instances.
param deployAcrTaskAgentPool = true
param acrTaskAgentPoolName = 'build-pool'
param acrTaskAgentPoolTier = 'S1'
param acrTaskAgentPoolCount = 1
param workloadProfiles = [
  {
    name: 'Consumption'
    workloadProfileType: 'Consumption'
  }
  {
    workloadProfileType: 'D4'
    name: 'main'
    minimumCount: 0
    maximumCount: 1
  }
]
param containerAppsList = [
  {
    name: null
    external: true
    service_name: 'orchestrator'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    canonical_name: 'ORCHESTRATOR_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'AppConfigurationDataReader'
      'CognitiveServicesUser'
      'CognitiveServicesOpenAIUser'
      'AcrPull'
      'CosmosDBBuiltInDataContributor'
      'SearchIndexDataReader'
      'StorageBlobDataReader'
      'KeyVaultSecretsUser'
    ]
  }
  {
    name: null
    external: true
    service_name: 'frontend'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    canonical_name: 'FRONTEND_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'FoundryAgentConsumer'
      'AppConfigurationDataReader'
      'AcrPull'
      'SearchIndexDataReader'
      'StorageBlobDataReader'
      'StorageBlobDelegator'
      'KeyVaultSecretsUser'
    ]
  }
  {
    name: null
    external: true
    service_name: 'dataingest'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    cpu: '1.0'
    memory: '3.0Gi'
    canonical_name: 'DATA_INGEST_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'AppConfigurationDataReader'
      'CognitiveServicesUser'
      'CognitiveServicesOpenAIUser'
      'CosmosDBBuiltInDataContributor'
      'AcrPull'
      'SearchIndexDataContributor'
      'StorageBlobDataContributor'
      'KeyVaultSecretsUser'
    ]
  }
]

// ----------------------------------------------------------------------
// Durable Task Scheduler
// ----------------------------------------------------------------------
param deployDurableTaskScheduler = false
param durableTaskSchedulerName = null
param durableTaskHubName = 'agent-lz'
param durableTaskSchedulerSku = 'Consumption'
param durableTaskSchedulerCapacity = 1

// ----------------------------------------------------------------------
// Storage and Cosmos DB
// ----------------------------------------------------------------------
// Leave throughput null for serverless Cosmos DB accounts.
param storageAccountNetworkAclsBypass = 'AzureServices'
param storageAccountResourceAccessRules = []
param storageAccountAllowSharedKeyAccess = true
param storageAccountContainersList = [
  {
    name: 'documents-images'
    canonical_name: 'DOCUMENTS_IMAGES_STORAGE_CONTAINER'
  }
  {
    name: 'documents'
    canonical_name: 'DOCUMENTS_STORAGE_CONTAINER'
  }
  {
    name: 'conversation-cache'
    canonical_name: 'CONVERSATION_CACHE_STORAGE_CONTAINER'
  }
  {
    name: 'conversation-documents'
    canonical_name: 'CONVERSATION_DOCUMENTS_STORAGE_CONTAINER'
  }
  {
    name: 'nl2sql'
    canonical_name: 'NL2SQL_STORAGE_CONTAINER'
  }
]
param cosmosAccountCapabilities = ['EnableServerless']
param enableCosmosVectorSearch = false
param enableCosmosAnalyticalStorage = false
param dbDatabaseThroughput = null
param databaseContainersList = [
  {
    name: 'conversations'
    canonical_name: 'CONVERSATIONS_DATABASE_CONTAINER'
    partitionKey: '/principal_id'
    indexingPolicy: {
      compositeIndexes: [
        [
          { path: '/isDeleted', order: 'Ascending' }
          { path: '/_ts', order: 'Descending' }
        ]
        [
          { path: '/isDeleted', order: 'Ascending' }
          { path: '/name', order: 'Ascending' }
          { path: '/_ts', order: 'Descending' }
        ]
      ]
    }
  }
  {
    name: 'datasources'
    canonical_name: 'DATASOURCES_DATABASE_CONTAINER'
    partitionKey: '/id'
  }
  {
    name: 'prompts'
    canonical_name: 'PROMPTS_CONTAINER'
    partitionKey: '/id'
  }
  {
    name: 'mcp'
    canonical_name: 'MCP_CONTAINER'
    partitionKey: '/id'
  }
]

// ----------------------------------------------------------------------
// PostgreSQL
// ----------------------------------------------------------------------
// If enabled, provide the administrator object ID, principal name and principal type.
param deployPostgreSql = false
param postgreSqlServerName = ''
param postgreSqlDatabaseName = 'agentlz'
param postgreSqlVersion = '16'
param postgreSqlTier = 'Burstable'
param postgreSqlSkuName = 'Standard_B1ms'
param postgreSqlStorageSizeGb = 32
param postgreSqlBackupRetentionDays = 7
param postgreSqlHighAvailability = 'Disabled'
param postgreSqlGeoRedundantBackup = false
param postgreSqlStorageAutoGrow = false
param postgreSqlAdministratorObjectId = ''
param postgreSqlAdministratorPrincipalName = ''
param postgreSqlAdministratorPrincipalType = ''
param postgreSqlAllowedIpRanges = []

// ----------------------------------------------------------------------
// Jumpbox VM
// ----------------------------------------------------------------------
// Null deployJumpbox follows networkIsolation and the legacy deployVM flag.
// If a jumpbox will be created, supply a secure password through VM_ADMIN_PASSWORD
// or replace the vmAdminPassword assignment with a Key Vault reference, for example:
// param vmAdminPassword = az.getSecret('<subscription-id>', '<vault-rg>', '<vault-name>', '<secret-name>')
param deployJumpbox = null
param existingJumpboxResourceId = ''
param deployVM = true
param deployVmKeyVault = false
param deploySoftware = true
param vmName = ''
param vmUserName = ''
param vmAdminPassword = readEnvironmentVariable('VM_ADMIN_PASSWORD', '')
param vmSize = 'Standard_D2s_v3'
param vmImagePublisher = 'MicrosoftWindowsServer'
param vmImageOffer = 'WindowsServer'
param vmImageSku = '2022-datacenter-azure-edition'
param vmImageVersion = 'latest'
