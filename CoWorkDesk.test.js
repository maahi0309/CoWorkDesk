const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("CoWorkDesk", function () {
  let contract, user1, user2;

  beforeEach(async () => {
    [user1, user2] = await ethers.getSigners();

    const Factory = await ethers.getContractFactory("CoWorkDesk");
    contract = await Factory.deploy();
    await contract.waitForDeployment();
  });

  it("should book a desk successfully", async function () {
    await contract.connect(user1).book(1, 2, {
      value: ethers.parseEther("0.01"),
    });

    const desk = await contract.desks(1);
    expect(desk.booker).to.equal(user1.address);
  });

  it("should fail if deposit is 0", async function () {
    await expect(
      contract.connect(user1).book(1, 2, { value: 0 })
    ).to.be.revertedWith("deposit must be > 0");
  });

  it("should fail if desk already booked", async function () {
    await contract.connect(user1).book(1, 2, {
      value: ethers.parseEther("0.01"),
    });

    await expect(
      contract.connect(user2).book(1, 2, {
        value: ethers.parseEther("0.01"),
      })
    ).to.be.revertedWith("desk occupied");
  });

  it("should allow booker to release", async function () {
    await contract.connect(user1).book(1, 2, {
      value: ethers.parseEther("0.01"),
    });

    await contract.connect(user1).release(1);

    const desk = await contract.desks(1);
    expect(desk.released).to.equal(true);
  });

  it("should fail if non-booker tries to release", async function () {
    await contract.connect(user1).book(1, 2, {
      value: ethers.parseEther("0.01"),
    });

    await expect(
      contract.connect(user2).release(1)
    ).to.be.revertedWith("not the booker");
  });

  it("should allow force release after time", async function () {
    await contract.connect(user1).book(1, 1, {
      value: ethers.parseEther("0.01"),
    });

    await ethers.provider.send("evm_increaseTime", [7200]);
    await ethers.provider.send("evm_mine");

    await contract.connect(user2).forceRelease(1);

    const desk = await contract.desks(1);
    expect(desk.released).to.equal(true);
  });

  it("should fail if force release before time", async function () {
    await contract.connect(user1).book(1, 5, {
      value: ethers.parseEther("0.01"),
    });

    await expect(
      contract.connect(user2).forceRelease(1)
    ).to.be.revertedWith("grace not over");
  });
});