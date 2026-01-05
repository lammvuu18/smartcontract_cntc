// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Escrow {
    // Trạng thái giao dịch
    enum Status {
        Created,
        Accepted,
        Shipped,
        Completed,
        Cancelled
    }

    // Thông tin 1 giao dịch
    struct Deal {
        address buyer;
        address seller;
        uint256 amount;
        Status status;
    }

    uint256 public dealCount;
    mapping(uint256 => Deal) public deals; //mỗi dealcount là 1 giao dịch 

    /**
     * Buyer tạo giao dịch và gửi ETH vào contract
     external: gọi từ bên ngoài 
     payable: cho phép gửi eth, nếu ko có payable thì ko nhận tiền đc 
     */
     
    function createDeal(address _seller) external payable {
        // 1. Kiểm tra có gửi tiền không
        require(msg.value > 0, "Must send ETH");

        // 2. Tăng ID giao dịch
        dealCount++;

        // 3. Lưu giao dịch vào mapping
        deals[dealCount] = Deal({
            buyer: msg.sender, //msg.sender: là sender (ng gọi hàm)
            seller: _seller,
            amount: msg.value, //msg.value: số eth buyer gửi vào 
            status: Status.Created
        });
    }

    /**
     * Seller chấp nhận giao dịch
     */
    function acceptDeal(uint256 _dealId) external {
        Deal storage deal = deals[_dealId];

        // 1. Giao dịch phải tồn tại
        require(deal.amount > 0, "Deal does not exist");

        // 2. Chỉ seller mới được gọi
        require(msg.sender == deal.seller, "Only seller can accept");

        // 3. Trạng thái phải là Created
        require(deal.status == Status.Created, "Invalid deal status");

        // 4. Cập nhật trạng thái
        deal.status = Status.Accepted;
    }

    /**
     * Seller báo đã giao hàng
     */
    function markShipped(uint256 _dealId) external {
        Deal storage deal = deals[_dealId];

        // Chỉ seller mới được gọi
        require(msg.sender == deal.seller, "Only seller can mark shipped");

        // Phải ở trạng thái Accepted
        require(deal.status == Status.Accepted, "Deal not accepted");

        deal.status = Status.Shipped;
    }

    /**
     * Buyer xác nhận nhận hàng -> giải ngân tiền cho seller
     */
    function confirmReceived(uint256 _dealId) external {
        Deal storage deal = deals[_dealId];

        // Chỉ buyer mới được gọi
        require(msg.sender == deal.buyer, "Only buyer can confirm");

        // Phải ở trạng thái Shipped
        require(deal.status == Status.Shipped, "Deal not shipped");

        // Cập nhật trạng thái
        deal.status = Status.Completed;

        // Chuyển tiền cho seller
        (bool success, ) = payable(deal.seller).call{value: deal.amount}("");
        require(success, "Transfer failed");

    }

}
