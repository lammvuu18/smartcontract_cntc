// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * Smart Contract mô phỏng giao dịch VAY – CHO VAY trên blockchain
 * - Borrower (người vay) và Lender (người cho vay) tương tác thông qua ví blockchain
 * - Smart contract chỉ xử lý tài sản số (ETH/token)
 * - Việc quy đổi sang VND được thực hiện ngoài blockchain (off-chain)
 */
contract LoanEscrow {

    /**
     * Trạng thái của một khoản vay
     */
    enum LoanStatus {
        Requested,   // Người vay tạo yêu cầu vay
        Approved,    // Người cho vay chấp nhận khoản vay
        Disbursed,   // Người cho vay đã giải ngân
        Completed,   // Người vay xác nhận đã nhận tiền
        Cancelled
    }

    /**
     * Thông tin của một khoản vay
     */
    struct Loan {
        address borrower;   // Người vay (ví blockchain)
        address lender;     // Người cho vay (ví blockchain)
        uint256 amount;     // Số token (ETH) được vay trên blockchain
        LoanStatus status;  // Trạng thái khoản vay
    }

    uint256 public loanCount;
    mapping(uint256 => Loan) public loans; 
    // Mỗi loanCount tương ứng với một khoản vay

    /**
     * Borrower tạo yêu cầu vay và gửi giao dịch lên blockchain
     * external: hàm được gọi từ bên ngoài contract
     * payable: cho phép gửi ETH (token) vào smart contract
     */
    function requestLoan(address _lender) external payable {
        // Người vay phải gửi một lượng token > 0
        require(msg.value > 0, "Must send token amount");

        // Tăng ID khoản vay
        loanCount++;

        // Lưu thông tin khoản vay
        loans[loanCount] = Loan({
            borrower: msg.sender,   // msg.sender là người vay
            lender: _lender,        // người cho vay
            amount: msg.value,      // số token vay (ETH)
            status: LoanStatus.Requested
        });
    }

    /**
     * Lender chấp nhận khoản vay
     * Chỉ người cho vay được chỉ định mới có quyền gọi hàm này
     */
    function approveLoan(uint256 _loanId) external {
        Loan storage loan = loans[_loanId];

        // Khoản vay phải tồn tại
        require(loan.amount > 0, "Loan does not exist");

        // Chỉ lender mới được gọi
        require(msg.sender == loan.lender, "Only lender can approve");

        // Trạng thái phải là Requested
        require(loan.status == LoanStatus.Requested, "Invalid loan status");

        // Cập nhật trạng thái
        loan.status = LoanStatus.Approved;
    }

    /**
     * Lender thực hiện giải ngân khoản vay trên blockchain
     * (về mặt logic: xác nhận đã sẵn sàng giải ngân)
     */
    function disburseLoan(uint256 _loanId) external {
        Loan storage loan = loans[_loanId];

        // Chỉ lender mới được gọi
        require(msg.sender == loan.lender, "Only lender can disburse");

        // Phải ở trạng thái Approved
        require(loan.status == LoanStatus.Approved, "Loan not approved");

        loan.status = LoanStatus.Disbursed;
    }

    /**
     * Borrower xác nhận đã nhận tiền vay
     * Smart contract sẽ chuyển token (ETH) cho lender theo logic đã thỏa thuận
     */
    function confirmDisbursement(uint256 _loanId) external {
        Loan storage loan = loans[_loanId];

        // Chỉ borrower mới được gọi
        require(msg.sender == loan.borrower, "Only borrower can confirm");

        // Phải ở trạng thái Disbursed
        require(loan.status == LoanStatus.Disbursed, "Loan not disbursed");

        // Cập nhật trạng thái hoàn tất
        loan.status = LoanStatus.Completed;

        // Chuyển token (ETH) cho lender
        // Lưu ý: đây là giao dịch on-chain, quy đổi sang VND thực hiện off-chain
        (bool success, ) = payable(loan.lender).call{value: loan.amount}("");
        require(success, "Transfer failed");
    }
}
