// pass.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

// A pass for Clang: every program it compiles counts the sums it does, as it
// does them, by the part of the frame that asked (count.cpp prints them).

#include "parts.h"

#include <llvm/IR/IRBuilder.h>
#include <llvm/IR/InstrTypes.h>
#include <llvm/IR/IntrinsicInst.h>
#include <llvm/IR/Module.h>
#include <llvm/Demangle/Demangle.h>
#include <llvm/Passes/PassBuilder.h>
#include <llvm/Passes/PassPlugin.h>

#include <array>
#include <optional>
#include <string>
#include <vector>

using namespace llvm;

namespace
{
	// The part of the frame a function begins, if it is one of parts.h.
	std::optional<int> partOf(const Function& function)
	{
		const std::string name = demangle(function.getName().str());
		for (const Begins& begins : kBegins)
		{
			const std::size_t at = name.find(begins.function);
			// The whole of a name, and not one of a lambda within it.
			if (at == std::string::npos || (at > 0 && name[at - 1] != ':') || name.find("$_") != std::string::npos || name.find("::'lambda") != std::string::npos) { continue; }
			if (name[at + std::string(begins.function).size()] == '(') { return static_cast<int>(begins.part); }
		}
		return std::nullopt;
	}

	std::optional<Sum> calledSum(StringRef name)
	{
		const std::string called = demangle(name.str());
		const std::string plain = called.substr(0, called.find('('));
		const auto is = [&](std::initializer_list<const char*> names)
		{
			for (const char* const one : names)
			{
				if (plain == one || plain == std::string(one) + "f") { return true; }
			}
			return false;
		};
		if (is({ "sqrt", "hypot" })) { return Sum::Root; }
		if (is({ "sin", "cos", "sincos", "tan", "atan", "atan2", "asin", "acos", "exp", "expm1", "exp2", "log", "log2", "log10", "pow", "fmod", "remainder" })) { return Sum::Curve; }
		if (is({ "fmin", "fmax" })) { return Sum::Compare; }
		return std::nullopt;
	}

	void countIn(const BasicBlock& block, std::array<unsigned, kSums>& sums)
	{
		const auto add = [&](Sum sum, unsigned times) { sums[static_cast<std::size_t>(sum)] += times; };
		for (const Instruction& instruction : block)
		{
			const auto* const vector = dyn_cast<FixedVectorType>(instruction.getType());
			const unsigned lanes = vector ? vector->getNumElements() : 1;
			switch (instruction.getOpcode())
			{
			case Instruction::FAdd: case Instruction::FSub: add(Sum::Add, lanes); break;
			case Instruction::FMul: add(Sum::Multiply, lanes); break;
			case Instruction::FDiv: case Instruction::FRem: add(Sum::Divide, lanes); break;
			case Instruction::FCmp: add(Sum::Compare, lanes); break;
			case Instruction::Call: case Instruction::Invoke:
			{
				const Function* const called = cast<CallBase>(instruction).getCalledFunction();
				if (!called) { break; }
				switch (called->getIntrinsicID())
				{
				case Intrinsic::fmuladd: case Intrinsic::fma: add(Sum::Multiply, lanes); add(Sum::Add, lanes); break;
				case Intrinsic::sqrt: add(Sum::Root, lanes); break;
				case Intrinsic::minnum: case Intrinsic::maxnum: case Intrinsic::minimum: case Intrinsic::maximum: add(Sum::Compare, lanes); break;
				case Intrinsic::sin: case Intrinsic::cos: case Intrinsic::pow: case Intrinsic::exp: case Intrinsic::exp2: case Intrinsic::log: case Intrinsic::powi:
					add(Sum::Curve, lanes); break;
				case Intrinsic::not_intrinsic:
					if (const std::optional<Sum> sum = calledSum(called->getName())) { add(*sum, 1); }
					break;
				default: break;
				}
				break;
			}
			default: break;
			}
		}
	}

	// Before anything is folded into its callers: the parts stay functions.
	struct KeepParts : PassInfoMixin<KeepParts>
	{
		PreservedAnalyses run(Module& module, ModuleAnalysisManager&)
		{
			for (Function& function : module)
			{
				if (function.isDeclaration() || !partOf(function)) { continue; }
				function.removeFnAttr(Attribute::AlwaysInline);
				function.addFnAttr(Attribute::NoInline);
			}
			return PreservedAnalyses::none();
		}
		static bool isRequired() { return true; }
	};

	// After everything is made fast: what is left is what is done.
	struct Count : PassInfoMixin<Count>
	{
		PreservedAnalyses run(Module& module, ModuleAnalysisManager&)
		{
			LLVMContext& context = module.getContext();
			Type* const wide = Type::getInt64Ty(context);
			Type* const whole = Type::getInt32Ty(context);
			ArrayType* const table = ArrayType::get(ArrayType::get(wide, kSums), kParts);
			const auto ofThread = [&](const char* name, Type* type)
			{
				auto* const global = cast<GlobalVariable>(module.getOrInsertGlobal(name, type));
				global->setThreadLocalMode(GlobalVariable::InitialExecTLSModel);
				return global;
			};
			GlobalVariable* const allCounts = ofThread("xgeCounts", table);
			GlobalVariable* const partNow = ofThread("xgeCountPart", whole);
			const FunctionCallee enter = module.getOrInsertFunction("xgeCountEnter", whole, whole);
			const FunctionCallee leave = module.getOrInsertFunction("xgeCountLeave", Type::getVoidTy(context), whole);
			const FunctionCallee frame = module.getOrInsertFunction("xgeCountFrame", Type::getVoidTy(context), PointerType::getUnqual(context));

			for (Function& function : module)
			{
				if (function.isDeclaration() || function.getName().starts_with("xgeCount")) { continue; }
				std::vector<BasicBlock*> blocks;
				for (BasicBlock& block : function) { blocks.push_back(&block); }
				for (BasicBlock* const block : blocks)
				{
					std::array<unsigned, kSums> sums{};
					countIn(*block, sums);
					const auto at = block->getFirstInsertionPt();
					if (at == block->end()) { continue; }
					IRBuilder<> build(block, at);
					Value* counts = nullptr;
					Value* part = nullptr;
					for (unsigned sum = 0; sum < kSums; ++sum)
					{
						if (sums[sum] == 0) { continue; }
						if (!counts)
						{
							counts = build.CreateThreadLocalAddress(allCounts);
							part = build.CreateLoad(whole, build.CreateThreadLocalAddress(partNow));
						}
						Value* const one = build.CreateInBoundsGEP(table, counts, { ConstantInt::get(whole, 0), part, ConstantInt::get(whole, sum) });
						build.CreateStore(build.CreateAdd(build.CreateLoad(wide, one), ConstantInt::get(wide, sums[sum])), one);
					}
				}

				const bool isFrame = demangle(function.getName().str()) == "xge::Unseen::step(float)";
				const std::optional<int> part = partOf(function);
				if (!part && !isFrame) { continue; }
				Value* before = nullptr;
				if (part)
				{
					IRBuilder<> build(&function.getEntryBlock(), function.getEntryBlock().getFirstInsertionPt());
					before = build.CreateCall(enter, { ConstantInt::get(whole, *part) });
				}
				for (BasicBlock* const block : blocks)
				{
					Instruction* const last = block->getTerminator();
					if (!isa<ReturnInst>(last) && !isa<ResumeInst>(last)) { continue; }
					// A call that must be the last stays so.
					Instruction* const tail = block->getTerminatingMustTailCall();
					IRBuilder<> build(tail ? tail : last);
					if (part) { build.CreateCall(leave, { before }); }
					if (isFrame) { build.CreateCall(frame, { function.getArg(0) }); }
				}
			}
			return PreservedAnalyses::none();
		}
		static bool isRequired() { return true; }
	};
}

extern "C" LLVM_ATTRIBUTE_WEAK PassPluginLibraryInfo llvmGetPassPluginInfo()
{
	return { LLVM_PLUGIN_API_VERSION, "xge-count", "1", [](PassBuilder& builder)
	{
		builder.registerPipelineStartEPCallback([](ModulePassManager& passes, OptimizationLevel) { passes.addPass(KeepParts()); });
		builder.registerOptimizerLastEPCallback([](ModulePassManager& passes, OptimizationLevel) { passes.addPass(Count()); });
	} };
}
