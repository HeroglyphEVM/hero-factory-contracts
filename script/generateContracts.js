const fs = require("fs");
const path = require("path");

function getDirectories(path) {
  return fs.readdirSync(path).filter(function(file) {
    return fs.statSync(path + "/" + file).isDirectory();
  });
}

function getFiles(path) {
  return fs.readdirSync(path).filter(function(file) {
    return fs.statSync(path + "/" + file).isFile();
  });
}

function main() {
  const currentPathToBroadcast = path.join(__dirname, "..", "broadcast/Deploy.s.sol");
  const currentPathToDeployments = path.join(__dirname, "..", "deployments");
  const chains = getDirectories(currentPathToBroadcast);
  const Deploymentchains = getFiles(currentPathToDeployments);

  var deployments = {};
  var contractsAddresses = {};

  Deploymentchains.forEach((chain) => {
    if (!chain.endsWith(".json")) return;
    chain = chain.slice(0, -5);
    var deploymentObject = JSON.parse(
      fs.readFileSync(`${currentPathToDeployments}/${chain}.json`)
    );
    deployments[chain] = deploymentObject;
  });

  chains.forEach((chain) => {
    contractsAddresses[chain] = {};

    var broadCastObject = JSON.parse(
      fs.readFileSync(`${currentPathToBroadcast}/${chain}/run-latest.json`)
    );
    var transactionsCreate = broadCastObject.transactions.filter(
      (transaction) => transaction.transactionType == "CREATE"
    );

    transactionsCreate.forEach((transaction) => {
      const contractName = deployments[chain][transaction.contractAddress] || transaction.contractName;
      contractsAddresses[chain][contractName] = transaction.contractAddress;
    });

    // Generate the filename and ensure output directory exists
    const outputDir = path.join(__dirname, "deployedContracts");
    const outputFilePath = path.join(outputDir, `${chain}.json`);

    let existingData = {};
    if (fs.existsSync(outputFilePath)) {
        existingData = JSON.parse(fs.readFileSync(outputFilePath, "utf8"));
    }
    const updatedData = { ...existingData, ...contractsAddresses[chain] };

    // Write JSON to file
    if (!fs.existsSync(outputDir)) {
      fs.mkdirSync(outputDir);
    }
    fs.writeFileSync(outputFilePath, JSON.stringify(updatedData, null, 2));
  });
}

try {
  main();
} catch (error) {
  console.error(error);
  process.exitCode = 1;
}