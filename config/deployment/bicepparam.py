"""Compile operator Bicep inputs and render the generated azd deployment file.

Parameters the Bicep entry point does not declare are dropped. The VM admin password
is read from the azd environment rather than written into the generated file.
"""

from __future__ import annotations

import argparse
import json
import logging
import os
import re
import shutil
import subprocess
from pathlib import Path
from typing import Any, Mapping

from config.deployment.input_types import NULLABLE_BOOLEANS
from util.azure_cli import resolve_az_command

_PARAM_DECLARATION = re.compile(r"^param\s+(\w+)\s+(\S+)", re.MULTILINE)
_IDENTIFIER = re.compile(r"[A-Za-z_]\w*")
_PLACEHOLDER = re.compile(r"\$\{([A-Z0-9_]+)(?:=([^}]*))?\}")
_ENVIRONMENT_READS = {"vmAdminPassword": ("VM_ADMIN_PASSWORD", "")}
SECURE_ENVIRONMENT_KEYS = {
    "vmAdminPassword": "VM_ADMIN_PASSWORD",
    "existingApplicationInsightsConnectionString": "EXISTING_APPLICATION_INSIGHTS_CONNECTION_STRING",
}

# Lifecycle hooks consume these established azd settings. Project the compiled
# values into the selected environment before resource-group and app selection.
ENVIRONMENT_KEYS = {
    "deployPostgreSql": "DEPLOY_POSTGRESQL",
    "postgreSqlServerName": "POSTGRESQL_SERVER_NAME",
    "postgreSqlDatabaseName": "POSTGRESQL_DATABASE_NAME",
    "postgreSqlVersion": "POSTGRESQL_VERSION",
    "postgreSqlTier": "POSTGRESQL_TIER",
    "postgreSqlSkuName": "POSTGRESQL_SKU_NAME",
    "postgreSqlStorageSizeGb": "POSTGRESQL_STORAGE_SIZE_GB",
    "postgreSqlBackupRetentionDays": "POSTGRESQL_BACKUP_RETENTION_DAYS",
    "postgreSqlHighAvailability": "POSTGRESQL_HIGH_AVAILABILITY",
    "postgreSqlGeoRedundantBackup": "POSTGRESQL_GEO_REDUNDANT_BACKUP",
    "postgreSqlStorageAutoGrow": "POSTGRESQL_STORAGE_AUTO_GROW",
    "postgreSqlAdministratorObjectId": "POSTGRESQL_ADMINISTRATOR_OBJECT_ID",
    "postgreSqlAdministratorPrincipalName": "POSTGRESQL_ADMINISTRATOR_PRINCIPAL_NAME",
    "postgreSqlAdministratorPrincipalType": "POSTGRESQL_ADMINISTRATOR_PRINCIPAL_TYPE",
    "location": "AZURE_LOCATION",
    "applicationResourceGroupName": "AZURE_APP_RESOURCE_GROUP",
    "networkResourceGroupName": "AZURE_NETWORK_RESOURCE_GROUP",
    "cosmosLocation": "AZURE_COSMOS_LOCATION",
    "searchServiceLocation": "AZURE_SEARCH_LOCATION",
    "speechServiceLocation": "AZURE_SPEECH_LOCATION",
    "principalType": "AZURE_PRINCIPAL_TYPE",
    "networkIsolation": "NETWORK_ISOLATION",
    "privateEndpointLocation": "AZURE_PE_LOCATION",
    "privateEndpointResourceGroupName": "AZURE_PE_RESOURCE_GROUP_NAME",
    "agentSubnetName": "AZURE_AGENT_SUBNET_NAME",
    "peSubnetName": "AZURE_PE_SUBNET_NAME",
    "applicationPeSubnetName": "AZURE_APPLICATION_PE_SUBNET_NAME",
    "azureBastionSubnetName": "AZURE_BASTION_SUBNET_NAME",
    "azureFirewallSubnetName": "AZURE_FIREWALL_SUBNET_NAME",
    "azureFirewallManagementSubnetName": "AZURE_FIREWALL_MANAGEMENT_SUBNET_NAME",
    "gatewaySubnetName": "AZURE_GATEWAY_SUBNET_NAME",
    "azureAppGatewaySubnetName": "AZURE_APP_GATEWAY_SUBNET_NAME",
    "jumpboxSubnetName": "AZURE_JUMPBOX_SUBNET_NAME",
    "acaEnvironmentSubnetName": "AZURE_ACA_ENVIRONMENT_SUBNET_NAME",
    "devopsBuildAgentsSubnetName": "AZURE_DEVOPS_BUILD_AGENTS_SUBNET_NAME",
    "powerPlatformSubnetName": "AZURE_POWER_PLATFORM_SUBNET_NAME",
    "aiGatewaySubnetName": "AZURE_AI_GATEWAY_SUBNET_NAME",
    "agentSubnetPrefix": "AZURE_AGENT_SUBNET_PREFIX",
    "acaEnvironmentSubnetPrefix": "AZURE_ACA_ENVIRONMENT_SUBNET_PREFIX",
    "peSubnetPrefix": "AZURE_PE_SUBNET_PREFIX",
    "azureBastionSubnetPrefix": "AZURE_BASTION_SUBNET_PREFIX",
    "azureFirewallSubnetPrefix": "AZURE_FIREWALL_SUBNET_PREFIX",
    "azureFirewallManagementSubnetPrefix": "AZURE_FIREWALL_MANAGEMENT_SUBNET_PREFIX",
    "gatewaySubnetPrefix": "AZURE_GATEWAY_SUBNET_PREFIX",
    "azureAppGatewaySubnetPrefix": "AZURE_APP_GATEWAY_SUBNET_PREFIX",
    "jumpboxSubnetPrefix": "AZURE_JUMPBOX_SUBNET_PREFIX",
    "devopsBuildAgentsSubnetPrefix": "AZURE_DEVOPS_BUILD_AGENTS_SUBNET_PREFIX",
    "applicationPeSubnetPrefix": "AZURE_APPLICATION_PE_SUBNET_PREFIX",
    "powerPlatformSubnetPrefix": "AZURE_POWER_PLATFORM_SUBNET_PREFIX",
    "aiGatewaySubnetPrefix": "AZURE_AI_GATEWAY_SUBNET_PREFIX",
    "deployAgentSubnet": "DEPLOY_AGENT_SUBNET",
    "deployPeSubnet": "DEPLOY_PE_SUBNET",
    "deployApplicationPeSubnet": "DEPLOY_APPLICATION_PE_SUBNET",
    "deployAzureBastionSubnet": "DEPLOY_AZURE_BASTION_SUBNET",
    "deployAzureFirewallSubnet": "DEPLOY_AZURE_FIREWALL_SUBNET",
    "deployAzureFirewallManagementSubnet": "DEPLOY_AZURE_FIREWALL_MANAGEMENT_SUBNET",
    "deployGatewaySubnet": "DEPLOY_GATEWAY_SUBNET",
    "deployAppGatewaySubnet": "DEPLOY_APP_GATEWAY_SUBNET",
    "deployJumpboxSubnet": "DEPLOY_JUMPBOX_SUBNET",
    "deployAcaEnvironmentSubnet": "DEPLOY_ACA_ENVIRONMENT_SUBNET",
    "deployDevopsBuildAgentsSubnet": "DEPLOY_DEVOPS_BUILD_AGENTS_SUBNET",
    "deployPowerPlatformSubnet": "DEPLOY_POWER_PLATFORM_SUBNET",
    "deployAiGatewaySubnet": "DEPLOY_AI_GATEWAY_SUBNET",
    "deploymentMode": "DEPLOYMENT_MODE",
    "useUAI": "USE_UAI",
    "enableAgenticRetrieval": "ENABLE_AGENTIC_RETRIEVAL",
    "retrievalBackend": "RETRIEVAL_BACKEND",
    "foundryIqPattern": "FOUNDRY_IQ_PATTERN",
    "foundryIqKnowledgeSourceKind": "FOUNDRY_IQ_KNOWLEDGE_SOURCE_KIND",
    "foundryIqApiVersion": "FOUNDRY_IQ_API_VERSION",
    "foundryIqKnowledgeRetrievalBillingPlan": "FOUNDRY_IQ_KNOWLEDGE_RETRIEVAL_BILLING_PLAN",
    "knowledgeBaseName": "KNOWLEDGE_BASE_NAME",
    "knowledgeBaseConnectionName": "KNOWLEDGE_BASE_CONNECTION_NAME",
    "foundryIqKnowledgeSourceName": "FOUNDRY_IQ_KNOWLEDGE_SOURCE_NAME",
    "foundryIqSearchIndexName": "FOUNDRY_IQ_SEARCH_INDEX_NAME",
    "foundryIqSemanticConfigurationName": "FOUNDRY_IQ_SEMANTIC_CONFIGURATION_NAME",
    "foundryIqBaseFilter": "FOUNDRY_IQ_BASE_FILTER",
    "foundryIqSecurityFieldName": "FOUNDRY_IQ_SECURITY_FIELD_NAME",
    "foundryIqStorageContainerName": "FOUNDRY_IQ_STORAGE_CONTAINER_NAME",
    "foundryIqStorageFolderPath": "FOUNDRY_IQ_STORAGE_FOLDER_PATH",
    "foundryIqIsAdlsGen2": "FOUNDRY_IQ_IS_ADLS_GEN2",
    "foundryIqContentExtractionMode": "FOUNDRY_IQ_CONTENT_EXTRACTION_MODE",
    "foundryIqAiServicesEndpoint": "FOUNDRY_IQ_AI_SERVICES_ENDPOINT",
    "foundryIqFilterAddOnEnabled": "FOUNDRY_IQ_FILTER_ADD_ON_ENABLED",
    "foundryIqMaxOutputDocuments": "FOUNDRY_IQ_MAX_OUTPUT_DOCUMENTS",
    "deployModelDeployments": "DEPLOY_MODEL_DEPLOYMENTS",
    "deployAAfAgentSvc": "DEPLOY_AAF_AGENT_SVC",
    "durableTaskHubName": "DURABLE_TASK_HUB_NAME",
    "durableTaskSchedulerSku": "DURABLE_TASK_SCHEDULER_SKU",
    "durableTaskSchedulerCapacity": "DURABLE_TASK_SCHEDULER_CAPACITY",
    "existingPrivateDnsZoneDurableTaskResourceId": "EXISTING_PRIVATE_DNS_ZONE_DURABLE_TASK_RESOURCE_ID",
    "grantHostedAgentProjectManager": "GRANT_HOSTED_AGENT_PROJECT_MANAGER",
    "grantProjectTraceEvaluationReader": "GRANT_PROJECT_TRACE_EVALUATION_READER",
    "grantProjectProtectedTraceContentReader": "GRANT_PROJECT_PROTECTED_TRACE_CONTENT_READER",
    "appRuntimeConfigurationMode": "APP_RUNTIME_CONFIGURATION_MODE",
    "deployCosmosDb": "DEPLOY_COSMOS_DB",
    "enableCosmosAnalyticalStorage": "ENABLE_COSMOS_ANALYTICAL_STORAGE",
    "deployAzureFirewall": "DEPLOY_AZURE_FIREWALL",
    "azureFirewallSku": "AZURE_FIREWALL_SKU",
    "enableFirewallDnsProxy": "ENABLE_FIREWALL_DNS_PROXY",
    "deployAcrTaskAgentPool": "DEPLOY_ACR_TASK_AGENT_POOL",
    "bastionSkuName": "BASTION_SKU_NAME",
    "bastionEnableTunneling": "BASTION_ENABLE_TUNNELING",
    "enableAcsMediaEgress": "ENABLE_ACS_MEDIA_EGRESS",
    "deployGroundingWithBing": "DEPLOY_GROUNDING_WITH_BING",
    "deployKeyVault": "DEPLOY_KEY_VAULT",
    "deployVmKeyVault": "DEPLOY_VM_KEY_VAULT",
    "deployLogAnalytics": "DEPLOY_LOG_ANALYTICS",
    "enablePrivateLogAnalytics": "ENABLE_PRIVATE_LOG_ANALYTICS",
    "deploySearchService": "DEPLOY_SEARCH_SERVICE",
    "deploySpeechService": "DEPLOY_SPEECH_SERVICE",
    "speechServiceSku": "SPEECH_SERVICE_SKU",
    "deployStorageAccount": "DEPLOY_STORAGE_ACCOUNT",
    "deployJumpbox": "DEPLOY_JUMPBOX",
    "deployBastion": "DEPLOY_BASTION",
    "deployNatGateway": "DEPLOY_NAT_GATEWAY",
    "existingJumpboxResourceId": "EXISTING_JUMPBOX_RESOURCE_ID",
    "existingBastionResourceId": "EXISTING_BASTION_RESOURCE_ID",
    "existingNatGatewayResourceId": "EXISTING_NAT_GATEWAY_RESOURCE_ID",
    "existingLogAnalyticsWorkspaceResourceId": "EXISTING_LOG_ANALYTICS_WORKSPACE_RESOURCE_ID",
    "existingApplicationInsightsResourceId": "EXISTING_APPLICATION_INSIGHTS_RESOURCE_ID",
    "allowMixedObservabilityWorkspaces": "ALLOW_MIXED_OBSERVABILITY_WORKSPACES",
    "hubIntegrationEgressNextHopIp": "HUB_INTEGRATION_EGRESS_NEXT_HOP_IP",
    "hubIntegrationExistingRouteTableResourceId": "HUB_INTEGRATION_EXISTING_ROUTE_TABLE_RESOURCE_ID",
    "hubIntegrationHubVnetResourceId": "HUB_INTEGRATION_HUB_VNET_RESOURCE_ID",
    "hubIntegrationCreateHubPeering": "HUB_INTEGRATION_CREATE_HUB_PEERING",
    "hubIntegrationPeeringAllowGatewayTransit": "HUB_INTEGRATION_PEERING_ALLOW_GATEWAY_TRANSIT",
    "hubIntegrationPeeringUseRemoteGateways": "HUB_INTEGRATION_PEERING_USE_REMOTE_GATEWAYS",
    "existingPrivateDnsZoneCogSvcsResourceId": "EXISTING_PRIVATE_DNS_ZONE_COGSVCS_RESOURCE_ID",
    "existingPrivateDnsZoneOpenAiResourceId": "EXISTING_PRIVATE_DNS_ZONE_OPENAI_RESOURCE_ID",
    "existingPrivateDnsZoneAiServicesResourceId": "EXISTING_PRIVATE_DNS_ZONE_AISERVICES_RESOURCE_ID",
    "existingPrivateDnsZoneSearchResourceId": "EXISTING_PRIVATE_DNS_ZONE_SEARCH_RESOURCE_ID",
    "existingPrivateDnsZoneCosmosResourceId": "EXISTING_PRIVATE_DNS_ZONE_COSMOS_RESOURCE_ID",
    "existingPrivateDnsZoneBlobResourceId": "EXISTING_PRIVATE_DNS_ZONE_BLOB_RESOURCE_ID",
    "existingPrivateDnsZoneKeyVaultResourceId": "EXISTING_PRIVATE_DNS_ZONE_KEYVAULT_RESOURCE_ID",
    "existingPrivateDnsZoneAppConfigResourceId": "EXISTING_PRIVATE_DNS_ZONE_APPCONFIG_RESOURCE_ID",
    "existingPrivateDnsZoneContainerAppsResourceId": "EXISTING_PRIVATE_DNS_ZONE_CONTAINERAPPS_RESOURCE_ID",
    "existingPrivateDnsZoneAcrResourceId": "EXISTING_PRIVATE_DNS_ZONE_ACR_RESOURCE_ID",
    "existingPrivateDnsZoneAzureMonitorResourceId": "EXISTING_PRIVATE_DNS_ZONE_AZUREMONITOR_RESOURCE_ID",
    "existingPrivateDnsZoneOmsOpsInsightsResourceId": "EXISTING_PRIVATE_DNS_ZONE_OMSOPSINSIGHTS_RESOURCE_ID",
    "existingPrivateDnsZoneOdsOpsInsightsResourceId": "EXISTING_PRIVATE_DNS_ZONE_ODSOPSINSIGHTS_RESOURCE_ID",
    "existingPrivateDnsZoneAzureAutomationResourceId": "EXISTING_PRIVATE_DNS_ZONE_AZUREAUTOMATION_RESOURCE_ID",
    "existingPrivateDnsZoneAppInsightsResourceId": "EXISTING_PRIVATE_DNS_ZONE_APPINSIGHTS_RESOURCE_ID",
    "dnsZoneLinkSuffix": "DNS_ZONE_LINK_SUFFIX",
    "deployVM": "DEPLOY_VM",
    "deploySoftware": "DEPLOY_SOFTWARE",
    "resourceNamingMode": "RESOURCE_NAMING_MODE",
    "cafWorkloadName": "CAF_WORKLOAD_NAME",
    "cafEnvironmentName": "CAF_ENVIRONMENT_NAME",
    "cafRegionName": "CAF_REGION_NAME",
    "cafInstance": "CAF_INSTANCE",
    "aiFoundryAccountCapabilityHostName": "AI_FOUNDRY_ACCOUNT_CAPABILITY_HOST_NAME",
    "aiFoundryProjectCapabilityHostName": "AI_FOUNDRY_PROJECT_CAPABILITY_HOST_NAME",
    "vmSize": "VM_SIZE",
    "useExistingVNet": "USE_EXISTING_VNET",
    "deploySubnets": "DEPLOY_SUBNETS",
    "sideBySideDeploy": "SIDE_BY_SIDE",
    "existingVnetResourceId": "EXISTING_VNET_RESOURCE_ID",
    "policyManagedPrivateDns": "POLICY_MANAGED_PRIVATE_DNS",
    "deployAiFoundry": "DEPLOY_AI_FOUNDRY",
    "deployAfProject": "DEPLOY_AF_PROJECT",
    "deployAppConfig": "DEPLOY_APP_CONFIG",
    "deployAppInsights": "DEPLOY_APP_INSIGHTS",
    "deployContainerApps": "DEPLOY_CONTAINER_APPS",
    "deployContainerEnv": "DEPLOY_CONTAINER_ENV",
    "deployContainerRegistry": "DEPLOY_CONTAINER_REGISTRY",
    "useCAppAPIKey": "USE_CAPP_API_KEY",
    "cosmosAccountCapabilities": "COSMOS_ACCOUNT_CAPABILITIES",
    "workloadProfiles": "WORKLOAD_PROFILES",
    "privateEndpointNames": "AZURE_PRIVATE_ENDPOINT_NAMES",
    "appConfigLabel": "APP_CONFIG_LABEL",
    "existingPrivateDnsZonePostgreSqlResourceId": "EXISTING_PRIVATE_DNS_ZONE_POSTGRESQL_RESOURCE_ID",
}
APPLICATION_SETTINGS = frozenset({
    "ORCHESTRATION_HOST", "APPLICATION_MODE", "ENABLE_CHAT_HISTORY",
    "ENABLE_USER_FEEDBACK", "ENABLE_PRIVATE_ATTACHMENTS",
    "DEPLOY_INGESTION_CONTAINER_APP", "DEPLOY_AGENT_APP_MCP", "MCP_TOOLSETS",
    "SEARCH_RAG_INDEX_NAME", "HOSTED_AGENT_RESOURCE_SCOPE",
    "HOSTED_AGENT_SSE_IDLE_TIMEOUT_SECONDS", "NATIVE_TOOL_SECRET_NAMES",
})


def parameter_source(root: Path, selected: Mapping[str, str] | None = None) -> Path:
    """Find the operator's declaration for the selected infrastructure provider."""
    from config.deployment.provider import resolve_provider
    selected = selected if selected is not None else resolve_provider(root)
    if selected["provider"] == "bicep" and selected.get("module") == "azd":
        return root / selected["path"] / "main.bicepparam"
    return root / "main.parameters.json"


def read_parameters(path: Path, environment: Mapping[str, str]) -> dict:
    """Use the native Bicep compiler to evaluate typed expressions and secret references."""
    if path.suffix.lower() != ".bicepparam":
        return json.loads(path.read_text(encoding="utf-8-sig"))
    bicep = shutil.which("bicep")
    command = ([bicep, "build-params", str(path.resolve()), "--stdout"] if bicep else
               [resolve_az_command(), "bicep", "build-params", "--file", str(path.resolve()), "--stdout"])
    try:
        result = subprocess.run(
            command, env={**os.environ, **environment}, capture_output=True,
            text=True, encoding="utf-8", timeout=240, check=False,
        )
        if result.returncode:
            detail = (result.stderr or result.stdout or "").strip()
            message = "Bicep parameter compilation failed. Check the Bicep diagnostics and required environment values."
            raise ValueError(f"{message}\n{detail}" if detail else message)
        document = json.loads(result.stdout)
        if "parametersJson" in document:
            document = json.loads(document["parametersJson"])
        if not isinstance(document.get("parameters"), dict):
            raise ValueError("Bicep compilation did not return a parameter document.")
        return document
    except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError) as exc:
        raise ValueError("Cannot compile the Bicep parameter file. Ensure Azure CLI and Bicep are installed.") from exc


def diagnostic_parameters(document: Mapping[str, Any]) -> dict:
    """Keep secure inputs usable for presence checks without storing their contents."""
    return {
        **document,
        "parameters": {
            name: ({"value": "[secure input supplied]" if entry.get("value") or "reference" in entry else ""}
                   if name in SECURE_ENVIRONMENT_KEYS else entry)
            for name, entry in document["parameters"].items()
        },
    }


def environment_values(document: Mapping[str, Any], environment: Mapping[str, str]) -> dict[str, str]:
    values = {name: entry["value"] for name, entry in document["parameters"].items() if "value" in entry}
    selected = environment.get("AZURE_ENV_NAME", "")
    if values.get("environmentName") not in (None, "", selected):
        raise ValueError("main.bicepparam environmentName must match the selected azd environment.")
    if environment.get("AGENTLZ_APP_ID") and values.get("applicationId") not in (
        None, "", environment["AGENTLZ_APP_ID"],
    ):
        raise ValueError("main.bicepparam applicationId conflicts with the bound application.")
    updates = {
        key: (value if isinstance(value, str) else
              "" if value is None and name not in NULLABLE_BOOLEANS else
              json.dumps(value, separators=(",", ":")))
        for name, key in ENVIRONMENT_KEYS.items() if name in values
        for value in (values[name],)
    }
    # Optional resource-group parameters follow azd's bound groups when empty.
    for name in ("applicationResourceGroupName", "networkResourceGroupName"):
        if not values.get(name):
            updates.pop(ENVIRONMENT_KEYS[name], None)
    if values.get("principalId"):
        updates["AZURE_PRINCIPAL_ID"] = values["principalId"]
    if "networkIsolation" in values:
        updates["AZURE_NETWORK_ISOLATION"] = updates["NETWORK_ISOLATION"]
    if "foundryIqIngestionPermissionOptions" in values:
        updates["FOUNDRY_IQ_INGESTION_PERMISSION_OPTIONS"] = values.get(
            "foundryIqIngestionPermissionOptionsJson", ""
        ) or json.dumps(values["foundryIqIngestionPermissionOptions"])
    if "foundryIqPattern" in values and not values.get("foundryIqKnowledgeSourceKind"):
        updates["FOUNDRY_IQ_KNOWLEDGE_SOURCE_KIND"] = (
            "searchIndex" if values["foundryIqPattern"] == "searchIndex" else "azureBlob"
        )
    for item in values.get("additionalAppConfigurationSettings", []):
        label = item.get("label")
        if label is None:
            label = values.get("appConfigLabel", "agent-lz")
        if item.get("name") in APPLICATION_SETTINGS and label == "agent-lz":
            updates[item["name"]] = item["value"]
    hosted = values.get("hostedAgent", {})
    for field, key in (("name", "HOSTED_AGENT_NAME"), ("image", "HOSTED_AGENT_IMAGE"),
                       ("version", "HOSTED_AGENT_IMAGE_VERSION"), ("startupCommand", "HOSTED_AGENT_STARTUP_COMMAND")):
        if hosted.get(field):
            updates[key] = hosted[field]
    for field, key in (("cpu", "HOSTED_AGENT_CONTAINER_CPU"), ("memory", "HOSTED_AGENT_CONTAINER_MEMORY")):
        if hosted.get("runtime", {}).get(field):
            updates[key] = hosted["runtime"][field]
    for protocol in hosted.get("protocols", []):
        if protocol.get("protocol") == "responses" and protocol.get("version"):
            updates["HOSTED_AGENT_RESPONSES_PROTOCOL_VERSION"] = protocol["version"]
    return updates


def sync_environment(path: Path, environment: Mapping[str, str]) -> None:
    """Persist input values for all lifecycle modules and the native azd provider."""
    document = read_parameters(path, environment)
    updates = environment_values(document, environment)
    for name, key in SECURE_ENVIRONMENT_KEYS.items():
        entry = document["parameters"].get(name, {})
        if entry.get("value"):
            updates[key] = entry["value"]
    selected = environment.get("AZURE_ENV_NAME", "")
    if not selected:
        raise ValueError("Select an azd environment before provisioning.")
    # azd accepts multiple KEY=value arguments in a single invocation. Bound
    # batches keep Windows process command lines comfortably below their limit.
    batch: list[str] = []
    def persist(arguments: list[str]) -> None:
        if not arguments:
            return
        result = subprocess.run(
            ["azd", "env", "set", *arguments, "--environment", selected, "--no-prompt"],
            capture_output=True, timeout=60, check=False,
        )
        if result.returncode:
            detail = (result.stderr or "").strip()
            message = "Could not save compiled Bicep inputs in the selected azd environment."
            raise ValueError(f"{message}\n{detail}" if detail else message)

    for key, value in updates.items():
        if environment.get(key) == value:
            continue
        argument = f"{key}={value}"
        if sum(len(item) + 3 for item in batch) + len(argument) > 12000:
            persist(batch)
            batch = []
        batch.append(argument)
    persist(batch)


def render_compiled_parameters(parameters: Mapping[str, Any], declared: Mapping[str, str]) -> str:
    """Render evaluated values literally and keep secure values out of generated source."""
    lines = ["using './main.bicep'", ""]
    for name, entry in parameters.items():
        if name not in declared:
            continue
        if "reference" in entry:
            reference = entry["reference"]
            parts = reference["keyVault"]["id"].strip("/").split("/")
            if len(parts) != 8 or parts[0].lower() != "subscriptions" or parts[2].lower() != "resourcegroups" or parts[6].lower() != "vaults":
                raise ValueError("Compiled secret reference must identify an Azure Key Vault.")
            args = [parts[1], parts[3], parts[7], reference["secretName"]]
            if reference.get("secretVersion"):
                args.append(reference["secretVersion"])
            expression = "az.getSecret(" + ", ".join(_quote(value) for value in args) + ")"
        elif name in SECURE_ENVIRONMENT_KEYS:
            expression = f"readEnvironmentVariable('{SECURE_ENVIRONMENT_KEYS[name]}', '')"
        elif name == "principalId" and not entry["value"]:
            expression = "readEnvironmentVariable('AZURE_PRINCIPAL_ID', '')"
        else:
            # JSON encoding followed by Bicep json() preserves nested strings,
            # nulls and explicit booleans without a second placeholder pass.
            expression = "json(" + _quote(json.dumps(entry["value"], ensure_ascii=False)) + ")"
        lines.append(f"param {name} = {expression}")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--sync-environment", action="store_true", required=True)
    args = parser.parse_args()
    try:
        sync_environment(args.input, os.environ)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        logging.error("%s", exc)
        return 1
    return 0


def declared_parameters(bicep_file: Path) -> dict[str, str]:
    return {name: kind for name, kind in _PARAM_DECLARATION.findall(bicep_file.read_text(encoding="utf-8"))}


def render_bicepparam(parameters: Mapping[str, Any], declared: Mapping[str, str], bicep_module: str = "./main.bicep") -> str:
    lines = [f"using '{bicep_module}'", ""]
    for name, entry in parameters.items():
        if name not in declared:
            continue
        lines.append(f"param {name} = {_render_parameter(name, entry['value'], declared[name])}")
    return "\n".join(lines) + "\n"


def _render_parameter(name: str, value: Any, kind: str) -> str:
    if name in _ENVIRONMENT_READS:
        variable, default = _ENVIRONMENT_READS[name]
        return f"readEnvironmentVariable('{variable}', '{default}')"
    is_string = kind.rstrip("?") == "string"
    if isinstance(value, str):
        if _PLACEHOLDER.search(value):
            return _string_expression(value, is_string)
        return _literal(_coerce(value, kind))
    return _literal(value)


def _coerce(text: str, kind: str) -> Any:
    # azd turned JSON string values into typed parameters; keep that behavior for literals.
    if kind.rstrip("?") == "string":
        return text
    if text in ("true", "false"):
        return text == "true"
    if text == "null":
        return None
    if kind.rstrip("?") == "int" and re.fullmatch(r"-?\d+", text):
        return int(text)
    return text


def _string_expression(text: str, is_string: bool) -> str:
    matches = list(_PLACEHOLDER.finditer(text))
    if len(matches) == 1 and matches[0].span() == (0, len(text)):
        expression = _environment_read(matches[0], is_string)
        return expression if is_string else f"json({expression})"
    parts = []
    position = 0
    for match in matches:
        parts.append(_escape(text[position:match.start()]))
        parts.append("${" + _environment_read(match, True) + "}")
        position = match.end()
    parts.append(_escape(text[position:]))
    return "'" + "".join(parts) + "'"


def _environment_read(match: re.Match[str], is_string: bool) -> str:
    # Mirror azd: an unset bare ${VAR} is an empty string. Non-string values fail at compile time.
    variable, default = match.group(1), match.group(2)
    if default is None:
        return f"readEnvironmentVariable('{variable}', '')" if is_string else f"readEnvironmentVariable('{variable}')"
    return f"readEnvironmentVariable('{variable}', {_quote(default)})"


def _literal(value: Any, depth: int = 0) -> str:
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        return _string_expression(value, True) if _PLACEHOLDER.search(value) else _quote(value)
    pad = "  " * (depth + 1)
    close = "  " * depth
    if isinstance(value, list):
        if not value:
            return "[]"
        items = "".join(f"{pad}{_literal(item, depth + 1)}\n" for item in value)
        return f"[\n{items}{close}]"
    if not value:
        return "{}"
    properties = "".join(f"{pad}{_key(key)}: {_literal(item, depth + 1)}\n" for key, item in value.items())
    return f"{{\n{properties}{close}}}"


def _quote(text: str) -> str:
    return f"'{_escape(text)}'"


def _escape(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\t", "\\t")
        .replace("${", "\\${")
    )


def _key(key: str) -> str:
    return key if _IDENTIFIER.fullmatch(key) else _quote(key)


if __name__ == "__main__":
    raise SystemExit(main())
