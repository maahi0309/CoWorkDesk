// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract CoWorkDesk {

    uint256 public constant MAX_DESKS = 20;
    uint256 public constant FORCE_RELEASE_GRACE = 30 minutes;

    struct Desk {
        uint256 deskId;
        address booker;
        uint256 startTime;
        uint256 endTime;
        uint256 depositAmount;
        bool released;
    }

    mapping(uint256 => Desk) public desks;

    event DeskBooked(uint256 indexed deskId, address indexed booker, uint256 endTime, uint256 deposit);
    event DeskReleased(uint256 indexed deskId, address indexed booker, uint256 deposit);
    event DeskForceReleased(uint256 indexed deskId, address indexed caller, address indexed oldBooker, uint256 deposit);

    modifier validDesk(uint256 deskId) {
        require(deskId >= 1 && deskId <= MAX_DESKS, "invalid desk ID");
        _;
    }

    modifier deskOccupied(uint256 deskId) {
        Desk storage d = desks[deskId];
        require(d.booker != address(0), "not occupied");
        require(d.released == false, "already released");
        _;
    }

    modifier onlyBooker(uint256 deskId) {
        require(msg.sender == desks[deskId].booker, "not the booker");
        _;
    }

    function book(uint256 deskId, uint256 durationHours)
        external payable validDesk(deskId)
    {
        require(msg.value > 0, "deposit must be > 0");
        require(durationHours >= 1 && durationHours <= 72, "invalid duration");

        require(
            desks[deskId].booker == address(0) || desks[deskId].released,
            "desk occupied"
        );

        desks[deskId] = Desk(
            deskId,
            msg.sender,
            block.timestamp,
            block.timestamp + (durationHours * 1 hours),
            msg.value,
            false
        );

        emit DeskBooked(deskId, msg.sender, desks[deskId].endTime, msg.value);
    }

    function release(uint256 deskId)
        external validDesk(deskId) deskOccupied(deskId) onlyBooker(deskId)
    {
        Desk storage d = desks[deskId];

        uint256 deposit = d.depositAmount;
        address booker = d.booker;

        d.released = true;
        d.depositAmount = 0;
        d.booker = address(0);

        emit DeskReleased(deskId, booker, deposit);

        payable(booker).transfer(deposit);
    }

    function forceRelease(uint256 deskId)
        external validDesk(deskId) deskOccupied(deskId)
    {
        Desk storage d = desks[deskId];

        require(
            block.timestamp > d.endTime + FORCE_RELEASE_GRACE,
            "grace not over"
        );

        uint256 reward = d.depositAmount;
        address oldBooker = d.booker;

        d.released = true;
        d.depositAmount = 0;
        d.booker = address(0);

        emit DeskForceReleased(deskId, msg.sender, oldBooker, reward);

        payable(msg.sender).transfer(reward);
    }
}