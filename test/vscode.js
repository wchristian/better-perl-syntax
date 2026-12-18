// Stands in for the vscode module in tests, which only exists inside VS Code: jest-mock-vscode's fake API, with node:test's mock
// functions. colors.test.js makes require("vscode") load this file.
const { mock } = require("node:test");
const { createVSCodeMock } = require("jest-mock-vscode");

module.exports = createVSCodeMock({ fn: implementation => mock.fn(implementation) });
