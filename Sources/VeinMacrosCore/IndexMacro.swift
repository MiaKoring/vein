// ===----------------------------------------------------------------------===
//
// This source file is part of the Amethyst Vein open source project
//
// Copyright (c) 2026 Mia Koring.
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
// ===----------------------------------------------------------------------===

import SwiftSyntax
import SwiftDiagnostics
import Foundation
import SwiftSyntaxMacros

enum IndexMacro {
    static func get(
        from classDecl: SwiftSyntax.ClassDeclSyntax,
        className: String,
        with frameworkName: String,
        in context: some MacroExpansionContext,
        allFieldNames: [String]
    ) -> MacroExpansionDeclSyntax? {
        let indexDeclarations: [MacroExpansionDeclSyntax] = classDecl
            .memberBlock
            .indexMacros(frameworkName: frameworkName)

        if indexDeclarations.count > 1 {
            let message = ErrorDiag(
                message: "Macro 'Model' doesn't support multiple index declaration macros.",
                severity: .error
            )
            for decl in indexDeclarations[1...] {
                context.diagnose(
                    Diagnostic(
                        node: decl,
                        message: message
                    )
                )
            }
        }

        guard let indexDeclaration = indexDeclarations.first else {
            return nil
        }

        guard
            let generic = indexDeclaration
                .genericArgumentClause?
                .arguments
                .first?
                .argument
                .trimmedDescription
        else {
            context.diagnose(
                Diagnostic(
                    node: indexDeclaration,
                    message: ErrorDiag(
                        message: "Macro 'Index' requires generic argument in <>.",
                        severity: .error
                    )
                )
            )
            return nil
        }

        if generic != className {
            let message = ErrorDiag(
                message: "Generic argument must match enclosing model type.",
                severity: .error
            )
            context.diagnose(
                Diagnostic(
                    node: indexDeclaration,
                    message: message
                )
            )
        }

        return indexDeclaration
    }
}
