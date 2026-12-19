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
    static func checkAndCollect(
        from classDecl: SwiftSyntax.ClassDeclSyntax,
        className: String,
        with frameworkName: String,
        in context: some MacroExpansionContext,
        allFieldNames: [String]
    ) -> [Set<String>] {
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
            return []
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
            return []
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

        let arrays = indexDeclaration.arguments.compactMap { labeledExpr in
            labeledExpr
                .expression
                .as(ArrayExprSyntax.self)?
                .elements
                .compactMap { element in
                    element.expression
                        .as(KeyPathExprSyntax.self)?
                        .components
                }
        }

        var indexSets = [Set<String>]()

        for array in arrays {
            var indexSet = Set<String>()
            for element in array {
                guard element.count == 1 else {
                    let error = ErrorDiag(message: "KeyPath must have 1 component.")
                    context.diagnose(Diagnostic(node: element, message: error))
                    continue
                }

                guard
                    let lastComponent = element
                        .last?
                        .component
                        .as(KeyPathPropertyComponentSyntax.self)
                else {
                    continue
                }

                guard allFieldNames.contains(lastComponent.trimmedDescription) else {
                    let error = ErrorDiag(
                        message: "'\(lastComponent.trimmedDescription)' is not a valid field of '\(className)'."
                    )
                    context.diagnose(Diagnostic(node: lastComponent, message: error))
                    continue
                }

                indexSet.insert(lastComponent.trimmedDescription)
            }

            indexSets.append(indexSet)
        }

        return indexSets
    }
}
