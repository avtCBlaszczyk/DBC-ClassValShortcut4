namespace AltaVistaTechnology.ClassValuation.Sales;

using Microsoft.Sales.Document;
using Microsoft.Sales.Posting;
using Microsoft.Finance.Dimension;
using Microsoft.Finance.GeneralLedger.Setup;

/// <summary>
/// WO-001940 (SDD01) - Class Valuation
/// Require Shortcut Dimension 4 (Reason Code) on Sales Invoice lines.
/// When a user attempts to release or post a sales invoice that has one or
/// more lines without a Reason Code dimension value, a popup blocks the action
/// and lists the line(s) that still need a Reason Code.
/// </summary>
codeunit 50109 "CV Reason Code Dim Check"
{
    // Block posting of a sales invoice when any line is missing the Reason Code.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnBeforePostSalesDoc', '', false, false)]
    local procedure CheckReasonCodeOnBeforePost(var SalesHeader: Record "Sales Header")
    begin
        CheckSalesInvoiceLinesHaveReasonCode(SalesHeader);
    end;

    // Block release of a sales invoice when any line is missing the Reason Code.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnBeforeReleaseSalesDoc', '', false, false)]
    local procedure CheckReasonCodeOnBeforeRelease(var SalesHeader: Record "Sales Header")
    begin
        CheckSalesInvoiceLinesHaveReasonCode(SalesHeader);
    end;

    /// <summary>
    /// Verifies that every in-scope line of a sales invoice carries a value for
    /// Shortcut Dimension 4 (the Reason Code dimension). Raises a blocking error
    /// listing the offending line numbers when one or more are missing.
    /// </summary>
    procedure CheckSalesInvoiceLinesHaveReasonCode(SalesHeader: Record "Sales Header")
    var
        SalesLine: Record "Sales Line";
        GeneralLedgerSetup: Record "General Ledger Setup";
        DimensionMgt: Codeunit "DimensionManagement";
        ShortcutDimCode: array[8] of Code[20];
        MissingLineNos: Text;
    begin
        // Only sales invoices are in scope for WO-001940.
        if SalesHeader."Document Type" <> SalesHeader."Document Type"::Invoice then
            exit;

        // If Shortcut Dimension 4 is not configured in G/L Setup, there is nothing to enforce.
        GeneralLedgerSetup.Get();
        if GeneralLedgerSetup."Shortcut Dimension 4 Code" = '' then
            exit;

        // Inspect only "real" invoice lines - skip blank/comment/description-only lines.
        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        SalesLine.SetFilter(Type, '<>%1', SalesLine.Type::" ");
        SalesLine.SetFilter("No.", '<>%1', '');
        if SalesLine.FindSet() then
            repeat
                Clear(ShortcutDimCode);
                DimensionMgt.GetShortcutDimensions(SalesLine."Dimension Set ID", ShortcutDimCode);
                if ShortcutDimCode[4] = '' then
                    MissingLineNos := AppendLineNo(MissingLineNos, SalesLine."Line No.");
            until SalesLine.Next() = 0;

        if MissingLineNos <> '' then
            Error(ReasonCodeMissingErr, SalesHeader."No.", MissingLineNos);
    end;

    local procedure AppendLineNo(ExistingList: Text; LineNo: Integer): Text
    begin
        if ExistingList = '' then
            exit(Format(LineNo));
        exit(ExistingList + ', ' + Format(LineNo));
    end;

    var
        ReasonCodeMissingErr: Label 'A Reason Code (Shortcut Dimension 4) is required on every line of Sales Invoice %1.\The following line number(s) are missing a Reason Code: %2.\Enter a Reason Code on each line before releasing or posting the invoice.', Comment = '%1 = Sales Invoice No.; %2 = comma-separated list of line numbers missing a Reason Code';
}
