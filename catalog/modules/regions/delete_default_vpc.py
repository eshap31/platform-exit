"""Delete the default VPC of one region, if there is one and nothing uses it."""

import os
import sys

import boto3


def session(region: str, role_arn: str) -> boto3.Session:
    if not role_arn:
        return boto3.Session(region_name=region)
    # The regional endpoint's tokens also work in opt-in regions.
    home = os.environ.get("AWS_REGION", "eu-west-1")
    sts = boto3.client("sts", region_name=home, endpoint_url=os.environ.get("AWS_ENDPOINT_URL", f"https://sts.{home}.amazonaws.com"))
    creds = sts.assume_role(RoleArn=role_arn, RoleSessionName="delete-default-vpc")["Credentials"]
    return boto3.Session(
        region_name=region,
        aws_access_key_id=creds["AccessKeyId"],
        aws_secret_access_key=creds["SecretAccessKey"],
        aws_session_token=creds["SessionToken"],
    )


def main() -> None:
    region = os.environ["VPC_REGION"]
    ec2 = session(region, os.environ.get("VPC_ROLE_ARN", "")).client("ec2")

    vpcs = ec2.describe_vpcs(Filters=[{"Name": "is-default", "Values": ["true"]}])["Vpcs"]
    if not vpcs:
        print(f"{region}: no default VPC")
        return
    vpc = vpcs[0]["VpcId"]
    in_vpc = [{"Name": "vpc-id", "Values": [vpc]}]

    # Anything running in a VPC has a network interface there.
    used = [n["NetworkInterfaceId"] for n in ec2.describe_network_interfaces(Filters=in_vpc)["NetworkInterfaces"]]
    if used:
        sys.exit(f"{region}: {vpc} is in use by {', '.join(used)}. Nothing was deleted.")

    for subnet in ec2.describe_subnets(Filters=in_vpc)["Subnets"]:
        ec2.delete_subnet(SubnetId=subnet["SubnetId"])
    attached = [{"Name": "attachment.vpc-id", "Values": [vpc]}]
    for igw in ec2.describe_internet_gateways(Filters=attached)["InternetGateways"]:
        ec2.detach_internet_gateway(InternetGatewayId=igw["InternetGatewayId"], VpcId=vpc)
        ec2.delete_internet_gateway(InternetGatewayId=igw["InternetGatewayId"])
    # AWS refuses this call while custom security groups or route tables remain.
    ec2.delete_vpc(VpcId=vpc)
    print(f"{region}: deleted {vpc}")


if __name__ == "__main__":
    main()
